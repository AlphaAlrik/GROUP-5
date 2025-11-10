from fastapi import FastAPI, UploadFile, File
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import tensorflow as tf
import numpy as np
import uuid
import shutil
import os
import json

app = FastAPI(
    title="Plant Disease Recognition API",
    description="API for detecting plant diseases from images",
    version="1.0.0"
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # For development only - restrict in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load model and disease data
print("Loading model...")
model = tf.keras.models.load_model("models\plant_leaves_disease_prediction.h5")
print(f"Model loaded successfully!")
print(f"Model input shape: {model.input_shape}")
print(f"Model output shape: {model.output_shape}")

with open("plant_disease.json", "r") as f:
    plant_disease = json.load(f)

print(f"Loaded {len(plant_disease)} disease classes")

# Get input size from model (assuming format: (None, height, width, channels))
MODEL_INPUT_SHAPE = model.input_shape
if len(MODEL_INPUT_SHAPE) == 4:
    IMG_HEIGHT = MODEL_INPUT_SHAPE[1] or 160  # Default to 160 if None
    IMG_WIDTH = MODEL_INPUT_SHAPE[2] or 160
else:
    # Fallback to default
    IMG_HEIGHT = 160
    IMG_WIDTH = 160

print(f"Using image size: {IMG_HEIGHT}x{IMG_WIDTH}")

# Helper functions
def extract_features(image_path):
    """Load image and convert to array for model prediction"""
    image = tf.keras.utils.load_img(image_path, target_size=(IMG_HEIGHT, IMG_WIDTH))
    array = tf.keras.utils.img_to_array(image)
    
    # Normalize pixel values to [0, 1] - common for most models
    # If your model was trained differently, adjust this
    array = array / 255.0
    
    return np.expand_dims(array, axis=0)

def model_predict(image_path):
    """Predict disease label using model"""
    img_array = extract_features(image_path)
    pred = model.predict(img_array, verbose=0)  # verbose=0 to suppress output
    
    # Get the predicted class index
    predicted_index = pred.argmax()
    confidence = float(pred[0][predicted_index])
    
    # Get label from dictionary keys
    disease_classes = list(plant_disease.keys())
    
    # Verify index is valid
    if predicted_index >= len(disease_classes):
        raise ValueError(f"Model predicted index {predicted_index} but only {len(disease_classes)} classes available")
    
    label = disease_classes[predicted_index]
    return label, confidence

# Routes
@app.get("/")
async def root():
    """Root endpoint with API information"""
    return {
        "message": "Plant Disease Recognition API",
        "version": "1.0.0",
        "model": "plant_disease_predictor.h5",
        "input_size": f"{IMG_HEIGHT}x{IMG_WIDTH}",
        "total_classes": len(plant_disease),
        "docs": "/docs",
        "endpoints": {
            "health": "/health",
            "predict": "/predict/with-image",
            "diseases": "/diseases/"
        }
    }

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy", 
        "model_loaded": True,
        "model_input_shape": str(model.input_shape),
        "total_classes": len(plant_disease)
    }

@app.get("/diseases/")
async def list_diseases():
    """Get list of all supported plant diseases"""
    return {
        "total_diseases": len(plant_disease),
        "diseases": list(plant_disease.keys())
    }

@app.post("/predict/with-image")
async def predict_disease_keep_image(img: UploadFile = File(..., description="Image of plant leaf to analyze")):
    """
    Predict plant disease and keep uploaded image for reference
    
    - *img*: Image file of plant leaf (JPG, PNG, etc.)
    """
    # More lenient file validation
    allowed_extensions = {'.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'}
    file_extension = os.path.splitext(img.filename or "")[1].lower()
    
    if not img.content_type or not img.content_type.startswith('image/'):
        if file_extension not in allowed_extensions:
            return JSONResponse(
                status_code=400,
                content={"error": f"File must be an image. Supported formats: {allowed_extensions}"}
            )
        # If content_type is missing but extension is valid, proceed
    
    os.makedirs("uploadimages", exist_ok=True)

    try:
        # Save uploaded file
        temp_name = f"temp_{uuid.uuid4().hex}_{img.filename or 'image'}"
        file_path = os.path.join("uploadimages", temp_name)
        
        with open(file_path, "wb") as buffer:
            shutil.copyfileobj(img.file, buffer)

        # Additional validation: check if file is actually an image
        try:
            from PIL import Image
            with Image.open(file_path) as test_image:
                test_image.verify()  # Verify it's a valid image
        except Exception as img_error:
            os.remove(file_path)
            return JSONResponse(
                status_code=400,
                content={"error": f"Invalid image file: {str(img_error)}"}
            )

        # Predict disease
        prediction_label, confidence = model_predict(file_path)
        prediction_info = plant_disease.get(prediction_label, {})
        
        # Ensure all required fields are present
        response_data = {
            "status": "success",
            "prediction": {
                "disease_name": prediction_label,
                "cause": prediction_info.get("cause", "No cause information available"),
                "cure": prediction_info.get("cure", "No cure information available"),
                "confidence": f"{confidence * 100:.2f}%"
            },
            "image_saved_as": temp_name,
            "image_url": f"/uploadimages/{temp_name}"
        }
        
        return JSONResponse(content=response_data)
    
    except Exception as e:
        # Clean up file if it exists
        if 'file_path' in locals() and os.path.exists(file_path):
            os.remove(file_path)
        error_response = {"error": f"Prediction failed: {str(e)}"}
        print(f"Prediction error: {str(e)}")  # Log the error
        return JSONResponse(
            status_code=500,
            content=error_response
        )
    

# Optional: Serve uploaded images if needed
@app.get("/uploadimages/{filename}")
async def get_uploaded_image(filename: str):
    """Get uploaded image by filename"""
    file_path = os.path.join("uploadimages", filename)
    if os.path.exists(file_path):
        from fastapi.responses import FileResponse
        return FileResponse(file_path)
    return JSONResponse(status_code=404, content={"error": "File not found"})


# Run with: uvicorn main:app --host 0.0.0.0 --port 8000
if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)