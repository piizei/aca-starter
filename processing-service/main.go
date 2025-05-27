package main

import (
	"encoding/json"
	"fmt"
	"log"
	"math/rand"
	"net/http"
	"os"
	"time"
)

// Request structures
type ProcessOrderRequest struct {
	OrderID    string `json:"order_id"`
	ItemsCount int    `json:"items_count"`
}

type EstimateDeliveryRequest struct {
	PizzaCount int    `json:"pizza_count"`
	Location   string `json:"location,omitempty"`
}

// Response structures
type ProcessOrderResponse struct {
	OrderID                   string `json:"order_id"`
	EstimatedDeliveryMinutes  int    `json:"estimated_delivery_minutes"`
	ProcessingStatus          string `json:"processing_status"`
	Message                   string `json:"message"`
	Timestamp                 time.Time `json:"timestamp"`
}

type EstimateDeliveryResponse struct {
	EstimatedMinutes int       `json:"estimated_minutes"`
	Factors          []string  `json:"factors"`
	Timestamp        time.Time `json:"timestamp"`
}

type HealthResponse struct {
	Status    string    `json:"status"`
	Service   string    `json:"service"`
	Timestamp time.Time `json:"timestamp"`
}

// Delivery estimation logic
func calculateDeliveryTime(itemsCount int) (int, []string) {
	// Base preparation time
	baseTime := 15 // 15 minutes base
	
	// Add time based on number of items
	prepTime := baseTime + (itemsCount * 3) // 3 minutes per pizza
	
	// Add random factor for kitchen load (0-10 minutes)
	rand.Seed(time.Now().UnixNano())
	kitchenLoad := rand.Intn(11) // 0-10 minutes
	
	// Add delivery time (10-20 minutes)
	deliveryTime := 10 + rand.Intn(11) // 10-20 minutes
	
	totalTime := prepTime + kitchenLoad + deliveryTime
	
	factors := []string{
		fmt.Sprintf("Base preparation: %d minutes", baseTime),
		fmt.Sprintf("Items preparation: %d minutes (%d items)", itemsCount*3, itemsCount),
		fmt.Sprintf("Kitchen load: %d minutes", kitchenLoad),
		fmt.Sprintf("Delivery time: %d minutes", deliveryTime),
	}
	
	return totalTime, factors
}

// Process order handler
func processOrderHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		w.WriteHeader(http.StatusMethodNotAllowed)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "Method not allowed. Use POST.",
		})
		return
	}

	var req ProcessOrderRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		w.WriteHeader(http.StatusBadRequest)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "Invalid JSON payload",
		})
		return
	}

	// Validate request
	if req.OrderID == "" {
		w.WriteHeader(http.StatusBadRequest)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "order_id is required",
		})
		return
	}

	if req.ItemsCount <= 0 {
		w.WriteHeader(http.StatusBadRequest)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "items_count must be greater than 0",
		})
		return
	}

	// Calculate delivery estimation
	estimatedMinutes, factors := calculateDeliveryTime(req.ItemsCount)
	
	// Log the processing
	log.Printf("Processing order %s with %d items. Estimated delivery: %d minutes", 
		req.OrderID, req.ItemsCount, estimatedMinutes)

	response := ProcessOrderResponse{
		OrderID:                  req.OrderID,
		EstimatedDeliveryMinutes: estimatedMinutes,
		ProcessingStatus:         "processed",
		Message:                  fmt.Sprintf("Order %s processed successfully. Estimated delivery in %d minutes.", req.OrderID, estimatedMinutes),
		Timestamp:                time.Now(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)

	// Log factors for debugging
	log.Printf("Delivery estimation factors for order %s: %v", req.OrderID, factors)
}

// Estimate delivery handler (standalone estimation)
func estimateDeliveryHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		w.WriteHeader(http.StatusMethodNotAllowed)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "Method not allowed. Use POST.",
		})
		return
	}

	var req EstimateDeliveryRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		w.WriteHeader(http.StatusBadRequest)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "Invalid JSON payload",
		})
		return
	}

	if req.PizzaCount <= 0 {
		w.WriteHeader(http.StatusBadRequest)
		json.NewEncoder(w).Encode(map[string]string{
			"error": "pizza_count must be greater than 0",
		})
		return
	}

	estimatedMinutes, factors := calculateDeliveryTime(req.PizzaCount)

	response := EstimateDeliveryResponse{
		EstimatedMinutes: estimatedMinutes,
		Factors:          factors,
		Timestamp:        time.Now(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Health check handler
func healthHandler(w http.ResponseWriter, r *http.Request) {
	response := HealthResponse{
		Status:    "healthy",
		Service:   "processing-service",
		Timestamp: time.Now(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Root handler
func rootHandler(w http.ResponseWriter, r *http.Request) {
	response := map[string]interface{}{
		"service":   "pizza-order-processing-service",
		"version":   "1.0.0",
		"endpoints": []string{
			"POST /api/process-order - Process pizza order and estimate delivery",
			"POST /api/estimate-delivery - Get delivery time estimation",
			"GET /health - Health check",
		},
		"description": "Pizza order processing and delivery estimation service",
		"timestamp":   time.Now(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// CORS middleware
func enableCORS(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")
		
		if r.Method == "OPTIONS" {
			w.WriteHeader(http.StatusOK)
			return
		}
		
		next(w, r)
	}
}

func main() {
	// Get port from environment variable or default to 8080
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Setup routes with CORS
	http.HandleFunc("/", enableCORS(rootHandler))
	http.HandleFunc("/health", enableCORS(healthHandler))
	http.HandleFunc("/api/process-order", enableCORS(processOrderHandler))
	http.HandleFunc("/api/estimate-delivery", enableCORS(estimateDeliveryHandler))

	// Log startup
	fmt.Printf("Pizza Order Processing Service starting on port %s\n", port)
	fmt.Printf("Available endpoints:\n")
	fmt.Printf("  GET / - Service information\n")
	fmt.Printf("  GET /health - Health check\n")
	fmt.Printf("  POST /api/process-order - Process pizza order\n")
	fmt.Printf("  POST /api/estimate-delivery - Estimate delivery time\n")

	// Start server
	log.Fatal(http.ListenAndServe(":"+port, nil))
}
