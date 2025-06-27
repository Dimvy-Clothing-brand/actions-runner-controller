#!/usr/bin/env python3
"""
Model serving application for Actions Runner Controller ML models
Provides REST API endpoints for model predictions
"""

from fastapi import FastAPI, HTTPException, BackgroundTasks
from fastapi.responses import Response
from pydantic import BaseModel, Field
from typing import List, Dict, Any, Optional
import pickle
import numpy as np
import pandas as pd
import logging
import os
import time
from datetime import datetime
from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST
import asyncio

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Prometheus metrics
REQUEST_COUNT = Counter('model_requests_total', 'Total model requests', ['model_type', 'status'])
REQUEST_DURATION = Histogram('model_request_duration_seconds', 'Model request duration')
MODEL_LOAD_TIME = Histogram('model_load_duration_seconds', 'Model loading duration')
ACTIVE_MODELS = Gauge('active_models_count', 'Number of active models')
PREDICTION_VALUES = Histogram('prediction_values', 'Distribution of prediction values', ['model_type'])

# Pydantic models
class PredictionRequest(BaseModel):
    features: List[float] = Field(..., description="Input features for prediction")
    model_version: Optional[str] = Field(None, description="Specific model version to use")

class PredictionResponse(BaseModel):
    prediction: List[float] = Field(..., description="Model prediction")
    model_type: str = Field(..., description="Type of model used")
    model_version: str = Field(..., description="Version of model used")
    timestamp: str = Field(..., description="Prediction timestamp")
    inference_time_ms: float = Field(..., description="Inference time in milliseconds")

class HealthResponse(BaseModel):
    status: str
    models_loaded: int
    uptime_seconds: float
    version: str

class ModelInfo(BaseModel):
    name: str
    type: str
    version: str
    loaded_at: str
    feature_count: int
    last_prediction: Optional[str] = None

# FastAPI app
app = FastAPI(
    title="Actions Runner Controller Model Serving API",
    description="ML model serving for runner analytics and optimization",
    version="1.0.0"
)

# Global state
models = {}
start_time = time.time()
app_version = "1.0.0"

class ModelManager:
    def __init__(self, model_dir: str = "models"):
        self.model_dir = model_dir
        self.models = {}
        self.load_models()
    
    def load_models(self):
        """Load all available models from the models directory"""
        if not os.path.exists(self.model_dir):
            logger.warning(f"Models directory {self.model_dir} does not exist")
            return
        
        for file in os.listdir(self.model_dir):
            if file.endswith('.pkl') and '_model' in file:
                model_name = file.replace('.pkl', '').replace('_model', '')
                try:
                    start_time = time.time()
                    with open(os.path.join(self.model_dir, file), 'rb') as f:
                        model = pickle.load(f)
                    
                    load_time = time.time() - start_time
                    MODEL_LOAD_TIME.observe(load_time)
                    
                    # Load metadata if available
                    metadata_file = os.path.join(self.model_dir, f"{model_name}_metadata.json")
                    metadata = {}
                    if os.path.exists(metadata_file):
                        import json
                        with open(metadata_file, 'r') as f:
                            metadata = json.load(f)
                    
                    self.models[model_name] = {
                        'model': model,
                        'metadata': metadata,
                        'loaded_at': datetime.now().isoformat(),
                        'version': metadata.get('model_version', '1.0.0'),
                        'last_prediction': None
                    }
                    
                    logger.info(f"Loaded model: {model_name} (load time: {load_time:.3f}s)")
                
                except Exception as e:
                    logger.error(f"Failed to load model {model_name}: {e}")
        
        ACTIVE_MODELS.set(len(self.models))
        logger.info(f"Loaded {len(self.models)} models successfully")
    
    def get_model(self, model_name: str):
        """Get a specific model"""
        return self.models.get(model_name)
    
    def list_models(self):
        """List all available models"""
        return list(self.models.keys())
    
    def predict(self, model_name: str, features: np.ndarray):
        """Make prediction with specified model"""
        if model_name not in self.models:
            raise ValueError(f"Model {model_name} not found")
        
        model_info = self.models[model_name]
        model = model_info['model']
        
        start_time = time.time()
        prediction = model.predict(features)
        inference_time = (time.time() - start_time) * 1000  # Convert to milliseconds
        
        # Update last prediction time
        model_info['last_prediction'] = datetime.now().isoformat()
        
        # Record metrics
        PREDICTION_VALUES.labels(model_type=model_name).observe(prediction[0] if len(prediction) > 0 else 0)
        
        return prediction, inference_time, model_info['version']

# Initialize model manager
model_manager = ModelManager()

@app.on_event("startup")
async def startup_event():
    """Initialize the application"""
    logger.info("Starting Model Serving API...")
    global models
    models = model_manager.models

@app.get("/", response_model=Dict[str, str])
async def root():
    """Root endpoint"""
    return {
        "message": "Actions Runner Controller Model Serving API",
        "version": app_version,
        "status": "healthy"
    }

@app.get("/health", response_model=HealthResponse)
async def health():
    """Health check endpoint"""
    uptime = time.time() - start_time
    return HealthResponse(
        status="healthy",
        models_loaded=len(model_manager.models),
        uptime_seconds=uptime,
        version=app_version
    )

@app.get("/metrics")
async def metrics():
    """Prometheus metrics endpoint"""
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)

@app.get("/models", response_model=Dict[str, List[ModelInfo]])
async def list_models():
    """List all available models"""
    model_info = []
    for name, info in model_manager.models.items():
        model_info.append(ModelInfo(
            name=name,
            type=info['metadata'].get('model_type', 'unknown'),
            version=info['version'],
            loaded_at=info['loaded_at'],
            feature_count=info['metadata'].get('feature_count', 0),
            last_prediction=info['last_prediction']
        ))
    
    return {"models": model_info}

@app.get("/models/{model_name}")
async def get_model_info(model_name: str):
    """Get information about a specific model"""
    model_info = model_manager.get_model(model_name)
    if not model_info:
        raise HTTPException(status_code=404, detail=f"Model {model_name} not found")
    
    return {
        "name": model_name,
        "metadata": model_info['metadata'],
        "loaded_at": model_info['loaded_at'],
        "version": model_info['version'],
        "last_prediction": model_info['last_prediction']
    }

@app.post("/predict/{model_name}", response_model=PredictionResponse)
async def predict(model_name: str, request: PredictionRequest):
    """Make prediction with specified model"""
    with REQUEST_DURATION.time():
        try:
            # Validate model exists
            if model_name not in model_manager.models:
                REQUEST_COUNT.labels(model_type=model_name, status="error").inc()
                raise HTTPException(status_code=404, detail=f"Model {model_name} not found")
            
            # Prepare features
            features = np.array(request.features).reshape(1, -1)
            
            # Make prediction
            prediction, inference_time, model_version = model_manager.predict(model_name, features)
            
            REQUEST_COUNT.labels(model_type=model_name, status="success").inc()
            
            return PredictionResponse(
                prediction=prediction.tolist(),
                model_type=model_name,
                model_version=model_version,
                timestamp=datetime.now().isoformat(),
                inference_time_ms=inference_time
            )
        
        except ValueError as e:
            REQUEST_COUNT.labels(model_type=model_name, status="error").inc()
            raise HTTPException(status_code=400, detail=str(e))
        except Exception as e:
            REQUEST_COUNT.labels(model_type=model_name, status="error").inc()
            logger.error(f"Prediction error for {model_name}: {e}")
            raise HTTPException(status_code=500, detail="Internal server error")

@app.post("/predict/batch/{model_name}")
async def batch_predict(model_name: str, requests: List[PredictionRequest]):
    """Make batch predictions with specified model"""
    if model_name not in model_manager.models:
        raise HTTPException(status_code=404, detail=f"Model {model_name} not found")
    
    results = []
    for req in requests:
        try:
            features = np.array(req.features).reshape(1, -1)
            prediction, inference_time, model_version = model_manager.predict(model_name, features)
            
            results.append(PredictionResponse(
                prediction=prediction.tolist(),
                model_type=model_name,
                model_version=model_version,
                timestamp=datetime.now().isoformat(),
                inference_time_ms=inference_time
            ))
        except Exception as e:
            logger.error(f"Batch prediction error: {e}")
            results.append({"error": str(e)})
    
    return {"results": results}

@app.post("/reload-models")
async def reload_models(background_tasks: BackgroundTasks):
    """Reload all models from disk"""
    background_tasks.add_task(model_manager.load_models)
    return {"message": "Model reload initiated"}

# Add model-specific endpoints
@app.post("/predict/runner-analytics")
async def predict_runner_analytics(
    cpu_usage: float,
    memory_usage: float,
    queue_time: float,
    hour: int,
    day_of_week: int,
    is_weekend: bool,
    node_type: int
):
    """Predict job duration based on runner analytics"""
    features = [cpu_usage, memory_usage, queue_time, hour, day_of_week, int(is_weekend), node_type]
    request = PredictionRequest(features=features)
    return await predict("runner-analytics", request)

@app.post("/predict/workload-prediction")
async def predict_workload(
    hour_of_day: int,
    day_of_week: int,
    month: int,
    avg_job_duration: float,
    peak_cpu_usage: float
):
    """Predict required number of active runners"""
    features = [hour_of_day, day_of_week, month, avg_job_duration, peak_cpu_usage]
    request = PredictionRequest(features=features)
    return await predict("workload-prediction", request)

@app.post("/predict/resource-optimization")
async def predict_efficiency(
    cpu_usage: float,
    memory_usage: float,
    job_duration: float,
    queue_time: float
):
    """Predict if resource allocation is efficient"""
    features = [cpu_usage, memory_usage, job_duration, queue_time]
    request = PredictionRequest(features=features)
    return await predict("resource-optimization", request)

@app.post("/predict/anomaly-detection")
async def detect_anomaly(
    cpu_usage: float,
    memory_usage: float,
    job_duration: float,
    queue_time: float,
    success_rate: float
):
    """Detect if runner metrics are anomalous"""
    features = [cpu_usage, memory_usage, job_duration, queue_time, success_rate]
    request = PredictionRequest(features=features)
    return await predict("anomaly-detection", request)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
