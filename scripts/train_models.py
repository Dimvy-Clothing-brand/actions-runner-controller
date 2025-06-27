#!/usr/bin/env python3
"""
Model Training Script for Actions Runner Controller
This script trains various ML models for runner analytics and optimization.
"""

import argparse
import logging
import os
import sys
from datetime import datetime
from pathlib import Path

import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split, GridSearchCV
from sklearn.ensemble import RandomForestRegressor, RandomForestClassifier, IsolationForest
from sklearn.metrics import mean_absolute_error, accuracy_score, classification_report
import mlflow
import mlflow.sklearn
import pickle
import json

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

class ModelTrainer:
    def __init__(self, mlflow_uri="sqlite:///mlflow.db"):
        self.mlflow_uri = mlflow_uri
        mlflow.set_tracking_uri(mlflow_uri)
        
    def load_data(self, data_path="data/raw"):
        """Load training data"""
        try:
            runner_metrics = pd.read_csv(f"{data_path}/runner_metrics.csv")
            workload_data = pd.read_csv(f"{data_path}/workload_data.csv")
            logger.info(f"Loaded data: {len(runner_metrics)} runner metrics, {len(workload_data)} workload records")
            return runner_metrics, workload_data
        except FileNotFoundError as e:
            logger.error(f"Data files not found: {e}")
            return None, None
    
    def train_runner_analytics_model(self, data):
        """Train runner analytics model to predict job duration"""
        logger.info("Training runner analytics model...")
        
        # Feature engineering
        data['timestamp'] = pd.to_datetime(data['timestamp'])
        data['hour'] = data['timestamp'].dt.hour
        data['day_of_week'] = data['timestamp'].dt.dayofweek
        data['is_weekend'] = data['day_of_week'] >= 5
        data['node_type_encoded'] = pd.Categorical(data['node_type']).codes
        
        # Features and target
        features = ['cpu_usage', 'memory_usage', 'queue_time', 'hour', 'day_of_week', 'is_weekend', 'node_type_encoded']
        X = data[features]
        y = data['job_duration']
        
        # Split data
        X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
        
        with mlflow.start_run(run_name=f"runner_analytics_{datetime.now().strftime('%Y%m%d_%H%M%S')}"):
            # Hyperparameter tuning
            param_grid = {
                'n_estimators': [100, 200],
                'max_depth': [10, 20, None],
                'min_samples_split': [2, 5]
            }
            
            rf = RandomForestRegressor(random_state=42)
            grid_search = GridSearchCV(rf, param_grid, cv=3, scoring='neg_mean_absolute_error', n_jobs=-1)
            grid_search.fit(X_train, y_train)
            
            model = grid_search.best_estimator_
            predictions = model.predict(X_test)
            mae = mean_absolute_error(y_test, predictions)
            
            # Log metrics and parameters
            mlflow.log_metric('mae', mae)
            mlflow.log_params(grid_search.best_params_)
            mlflow.log_param('model_type', 'runner_analytics')
            
            # Save model
            model_path = "models/runner_analytics_model.pkl"
            os.makedirs("models", exist_ok=True)
            with open(model_path, 'wb') as f:
                pickle.dump(model, f)
            
            # Log model to MLflow
            mlflow.sklearn.log_model(model, "runner_analytics_model")
            
            logger.info(f"Runner Analytics Model trained - MAE: {mae:.2f}")
            return model, mae
    
    def train_workload_prediction_model(self, data):
        """Train workload prediction model"""
        logger.info("Training workload prediction model...")
        
        data['timestamp'] = pd.to_datetime(data['timestamp'])
        
        features = ['hour_of_day', 'day_of_week', 'month', 'avg_job_duration', 'peak_cpu_usage']
        X = data[features]
        y = data['active_runners']
        
        X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
        
        with mlflow.start_run(run_name=f"workload_prediction_{datetime.now().strftime('%Y%m%d_%H%M%S')}"):
            model = RandomForestRegressor(n_estimators=150, max_depth=15, random_state=42)
            model.fit(X_train, y_train)
            
            predictions = model.predict(X_test)
            mae = mean_absolute_error(y_test, predictions)
            
            mlflow.log_metric('mae', mae)
            mlflow.log_param('model_type', 'workload_prediction')
            
            # Save model
            model_path = "models/workload_prediction_model.pkl"
            with open(model_path, 'wb') as f:
                pickle.dump(model, f)
            
            mlflow.sklearn.log_model(model, "workload_prediction_model")
            
            logger.info(f"Workload Prediction Model trained - MAE: {mae:.2f}")
            return model, mae
    
    def train_resource_optimization_model(self, data):
        """Train resource optimization model"""
        logger.info("Training resource optimization model...")
        
        # Create efficiency score
        data['efficiency_score'] = (data['success_rate'] * (1 - data['cpu_usage']/100) * (1 - data['memory_usage']/100))
        data['efficient'] = (data['efficiency_score'] > data['efficiency_score'].median()).astype(int)
        
        features = ['cpu_usage', 'memory_usage', 'job_duration', 'queue_time']
        X = data[features]
        y = data['efficient']
        
        X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
        
        with mlflow.start_run(run_name=f"resource_optimization_{datetime.now().strftime('%Y%m%d_%H%M%S')}"):
            model = RandomForestClassifier(n_estimators=100, random_state=42)
            model.fit(X_train, y_train)
            
            predictions = model.predict(X_test)
            accuracy = accuracy_score(y_test, predictions)
            
            mlflow.log_metric('accuracy', accuracy)
            mlflow.log_param('model_type', 'resource_optimization')
            
            # Save model
            model_path = "models/resource_optimization_model.pkl"
            with open(model_path, 'wb') as f:
                pickle.dump(model, f)
            
            mlflow.sklearn.log_model(model, "resource_optimization_model")
            
            logger.info(f"Resource Optimization Model trained - Accuracy: {accuracy:.3f}")
            return model, accuracy
    
    def train_anomaly_detection_model(self, data):
        """Train anomaly detection model"""
        logger.info("Training anomaly detection model...")
        
        features = ['cpu_usage', 'memory_usage', 'job_duration', 'queue_time', 'success_rate']
        X = data[features]
        
        with mlflow.start_run(run_name=f"anomaly_detection_{datetime.now().strftime('%Y%m%d_%H%M%S')}"):
            model = IsolationForest(contamination=0.1, random_state=42)
            model.fit(X)
            
            anomaly_scores = model.decision_function(X)
            anomalies = model.predict(X)
            anomaly_rate = (anomalies == -1).mean()
            
            mlflow.log_metric('anomaly_rate', anomaly_rate)
            mlflow.log_param('model_type', 'anomaly_detection')
            
            # Save model
            model_path = "models/anomaly_detection_model.pkl"
            with open(model_path, 'wb') as f:
                pickle.dump(model, f)
            
            mlflow.sklearn.log_model(model, "anomaly_detection_model")
            
            logger.info(f"Anomaly Detection Model trained - Anomaly Rate: {anomaly_rate:.3f}")
            return model, anomaly_rate

def main():
    parser = argparse.ArgumentParser(description='Train ML models for Actions Runner Controller')
    parser.add_argument('--model-type', choices=['all', 'runner-analytics', 'workload-prediction', 'resource-optimization', 'anomaly-detection'],
                        default='all', help='Type of model to train')
    parser.add_argument('--data-path', default='data/raw', help='Path to training data')
    parser.add_argument('--mlflow-uri', default='sqlite:///mlflow.db', help='MLflow tracking URI')
    parser.add_argument('--experiment-name', default='default', help='MLflow experiment name')
    
    args = parser.parse_args()
    
    # Initialize trainer
    trainer = ModelTrainer(args.mlflow_uri)
    mlflow.set_experiment(args.experiment_name)
    
    # Load data
    runner_data, workload_data = trainer.load_data(args.data_path)
    if runner_data is None or workload_data is None:
        logger.error("Failed to load data. Exiting.")
        sys.exit(1)
    
    # Train models based on type
    if args.model_type in ['all', 'runner-analytics']:
        trainer.train_runner_analytics_model(runner_data)
    
    if args.model_type in ['all', 'workload-prediction']:
        trainer.train_workload_prediction_model(workload_data)
    
    if args.model_type in ['all', 'resource-optimization']:
        trainer.train_resource_optimization_model(runner_data)
    
    if args.model_type in ['all', 'anomaly-detection']:
        trainer.train_anomaly_detection_model(runner_data)
    
    logger.info("Model training completed successfully!")

if __name__ == "__main__":
    main()
