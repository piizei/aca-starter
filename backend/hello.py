from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from pymongo import MongoClient
from pydantic import BaseModel, Field
from typing import List, Optional
from datetime import datetime
import os
import uvicorn
from bson import ObjectId

# Pydantic models
class Pizza(BaseModel):
    id: Optional[str] = Field(None, alias="_id")
    name: str
    description: str
    price: float
    image_url: str
    ingredients: List[str]
    size_options: List[str] = ["Small", "Medium", "Large"]

    class Config:
        populate_by_name = True

class OrderItem(BaseModel):
    pizza_id: str
    pizza_name: str
    size: str
    quantity: int
    unit_price: float
    total_price: float

class Order(BaseModel):
    id: Optional[str] = Field(None, alias="_id")
    customer_name: str
    customer_email: str
    customer_phone: str
    items: List[OrderItem]
    total_amount: float
    status: str = "pending"
    created_at: datetime = Field(default_factory=datetime.now)
    estimated_delivery: Optional[int] = None  # minutes

    class Config:
        populate_by_name = True

class CreateOrderRequest(BaseModel):
    customer_name: str
    customer_email: str
    customer_phone: str
    items: List[OrderItem]

# FastAPI app setup
app = FastAPI(title="Pizza Ordering Backend", version="1.0.0")

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, specify actual frontend URL
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# MongoDB connection
MONGODB_URL = os.getenv("MONGODB_CONNECTION_STRING", "mongodb://mongodb:27017")
client = MongoClient(MONGODB_URL)
db = client.pizza_ordering
pizzas_collection = db.pizzas
orders_collection = db.orders

def init_sample_data():
    """Initialize sample pizza data if collection is empty"""
    if pizzas_collection.count_documents({}) == 0:
        sample_pizzas = [
            {
                "name": "Margherita",
                "description": "Classic pizza with fresh tomatoes, mozzarella, and basil",
                "price": 12.99,
                "image_url": "/api/placeholder/300/200",
                "ingredients": ["tomatoes", "mozzarella", "basil", "olive oil"],
                "size_options": ["Small", "Medium", "Large"]
            },
            {
                "name": "Pepperoni",
                "description": "Traditional pepperoni pizza with mozzarella cheese",
                "price": 15.99,
                "image_url": "/api/placeholder/300/200",
                "ingredients": ["pepperoni", "mozzarella", "tomato sauce"],
                "size_options": ["Small", "Medium", "Large"]
            },
            {
                "name": "Hawaiian",
                "description": "Ham and pineapple with mozzarella cheese",
                "price": 16.99,
                "image_url": "/api/placeholder/300/200",
                "ingredients": ["ham", "pineapple", "mozzarella", "tomato sauce"],
                "size_options": ["Small", "Medium", "Large"]
            },
            {
                "name": "Quattro Stagioni",
                "description": "Four seasons pizza with mushrooms, artichokes, ham, and olives",
                "price": 19.99,
                "image_url": "/api/placeholder/300/200",
                "ingredients": ["mushrooms", "artichokes", "ham", "olives", "mozzarella"],
                "size_options": ["Small", "Medium", "Large"]
            },
            {
                "name": "Vegetarian",
                "description": "Fresh vegetables with mozzarella and herbs",
                "price": 17.99,
                "image_url": "/api/placeholder/300/200",
                "ingredients": ["bell peppers", "mushrooms", "onions", "tomatoes", "mozzarella", "herbs"],
                "size_options": ["Small", "Medium", "Large"]
            },
            {
                "name": "Meat Lovers",
                "description": "Loaded with pepperoni, sausage, ham, and bacon",
                "price": 21.99,
                "image_url": "/api/placeholder/300/200",
                "ingredients": ["pepperoni", "sausage", "ham", "bacon", "mozzarella"],
                "size_options": ["Small", "Medium", "Large"]
            }
        ]
        pizzas_collection.insert_many(sample_pizzas)
        print("Sample pizza data initialized")

# Initialize sample data on startup
@app.on_event("startup")
async def startup_event():
    init_sample_data()

# Health check endpoint
@app.get("/health")
async def health_check():
    try:
        # Test MongoDB connection
        client.admin.command('ping')
        return {"status": "healthy", "database": "connected"}
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"Database connection failed: {str(e)}")

# Pizza endpoints
@app.get("/api/pizzas", response_model=List[Pizza])
async def get_pizzas():
    """Get all available pizzas"""
    try:
        pizzas = list(pizzas_collection.find())
        for pizza in pizzas:
            pizza["_id"] = str(pizza["_id"])
        return pizzas
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch pizzas: {str(e)}")

@app.get("/api/pizzas/{pizza_id}", response_model=Pizza)
async def get_pizza(pizza_id: str):
    """Get a specific pizza by ID"""
    try:
        pizza = pizzas_collection.find_one({"_id": ObjectId(pizza_id)})
        if not pizza:
            raise HTTPException(status_code=404, detail="Pizza not found")
        pizza["_id"] = str(pizza["_id"])
        return pizza
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch pizza: {str(e)}")

# Order endpoints
@app.post("/api/orders", response_model=dict)
async def create_order(order_request: CreateOrderRequest):
    """Create a new pizza order"""
    try:
        # Calculate total amount
        total_amount = sum(item.total_price for item in order_request.items)
        
        # Create order document
        order_doc = {
            "customer_name": order_request.customer_name,
            "customer_email": order_request.customer_email,
            "customer_phone": order_request.customer_phone,
            "items": [item.dict() for item in order_request.items],
            "total_amount": total_amount,
            "status": "pending",
            "created_at": datetime.now()
        }
        
        # Insert order into database
        result = orders_collection.insert_one(order_doc)
        order_id = str(result.inserted_id)
        
        # Call processing service to get delivery estimation
        processing_service_url = os.getenv("PROCESSING_SERVICE_URL", "http://processing-service:8080")
        import requests
        try:
            response = requests.post(
                f"{processing_service_url}/api/process-order",
                json={"order_id": order_id, "items_count": len(order_request.items)},
                timeout=5
            )
            if response.status_code == 200:
                estimation_data = response.json()
                # Update order with estimation
                orders_collection.update_one(
                    {"_id": result.inserted_id},
                    {"$set": {"estimated_delivery": estimation_data.get("estimated_delivery_minutes", 30)}}
                )
        except Exception as e:
            print(f"Failed to get delivery estimation: {e}")
            # Set default estimation if processing service is unavailable
            orders_collection.update_one(
                {"_id": result.inserted_id},
                {"$set": {"estimated_delivery": 30}}
            )
        
        return {
            "order_id": order_id,
            "message": "Order created successfully",
            "total_amount": total_amount
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to create order: {str(e)}")

@app.get("/api/orders/{order_id}", response_model=Order)
async def get_order(order_id: str):
    """Get order details by ID"""
    try:
        order = orders_collection.find_one({"_id": ObjectId(order_id)})
        if not order:
            raise HTTPException(status_code=404, detail="Order not found")
        order["_id"] = str(order["_id"])
        return order
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch order: {str(e)}")

@app.get("/api/orders", response_model=List[Order])
async def get_orders(limit: int = 10):
    """Get recent orders"""
    try:
        orders = list(orders_collection.find().sort("created_at", -1).limit(limit))
        for order in orders:
            order["_id"] = str(order["_id"])
        return orders
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to fetch orders: {str(e)}")

class StatusUpdateRequest(BaseModel):
    status: str

@app.put("/api/orders/{order_id}/status")
async def update_order_status(order_id: str, request: StatusUpdateRequest):
    """Update order status"""
    try:
        valid_statuses = ["pending", "preparing", "baking", "ready", "delivered", "cancelled"]
        if request.status not in valid_statuses:
            raise HTTPException(status_code=400, detail=f"Invalid status. Must be one of: {valid_statuses}")
        
        result = orders_collection.update_one(
            {"_id": ObjectId(order_id)},
            {"$set": {"status": request.status}}
        )
        
        if result.matched_count == 0:
            raise HTTPException(status_code=404, detail="Order not found")
        
        return {"message": f"Order status updated to {request.status}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to update order status: {str(e)}")

@app.delete("/api/orders/{order_id}")
async def delete_order(order_id: str):
    """Delete an order (only allowed for pending or cancelled orders)"""
    try:
        # First check if order exists and get its status
        order = orders_collection.find_one({"_id": ObjectId(order_id)})
        if not order:
            raise HTTPException(status_code=404, detail="Order not found")
        
        # Only allow deletion of pending or cancelled orders
        if order["status"] not in ["pending", "cancelled"]:
            raise HTTPException(
                status_code=400, 
                detail="Can only delete pending or cancelled orders"
            )
        
        # Delete the order
        result = orders_collection.delete_one({"_id": ObjectId(order_id)})
        
        if result.deleted_count == 0:
            raise HTTPException(status_code=500, detail="Failed to delete order")
        
        return {"message": "Order deleted successfully"}
    except Exception as e:
        if isinstance(e, HTTPException):
            raise e
        raise HTTPException(status_code=500, detail=f"Failed to delete order: {str(e)}")

if __name__ == "__main__":
    # Ensure PORT is an integer
    port = int(os.getenv('PORT', '8080'))
    uvicorn.run("hello:app", host="0.0.0.0", port=port, reload=True)

