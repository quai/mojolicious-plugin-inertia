#!/bin/bash

# Development server runner for InertiaTest
# This script starts both the Vite dev server and Mojolicious server

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[DEV]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Check if we're in the right directory
if [ ! -f "cpanfile" ] || [ ! -f "app.pl" ]; then
    print_error "Please run this script from the inertia-mojo root directory"
    exit 1
fi

# Check if dependencies are installed
if [ ! -d "local" ]; then
    print_warning "Perl dependencies not found. Running setup..."
    ./script/setup.sh
fi

if [ ! -d "client/node_modules" ]; then
    print_warning "Node.js dependencies not found. Installing..."
    cd client && npm install && cd ..
fi

# Function to cleanup background processes
cleanup() {
    print_status "Shutting down development servers..."
    if [ ! -z "$VITE_PID" ]; then
        kill $VITE_PID 2>/dev/null || true
    fi
    if [ ! -z "$MORBO_PID" ]; then
        kill $MORBO_PID 2>/dev/null || true
    fi
    exit 0
}

# Set up signal handlers
trap cleanup SIGINT SIGTERM

print_status "Starting InertiaTest development environment..."
echo ""

# Clean any existing built assets to ensure development mode
if [ -d "public/dist" ]; then
    print_info "Removing built assets to ensure development mode..."
    rm -rf public/dist
fi

# Start Vite development server in the background
print_status "Starting Vite dev server on http://localhost:5173..."
cd client
npm run dev > ../vite.log 2>&1 &
VITE_PID=$!
cd ..

# Wait a moment for Vite to start
sleep 2

# Check if Vite started successfully
if ! kill -0 $VITE_PID 2>/dev/null; then
    print_error "Failed to start Vite dev server"
    print_info "Check vite.log for details"
    exit 1
fi

print_status "Vite dev server started (PID: $VITE_PID)"

# Start Mojolicious development server
print_status "Starting Mojolicious server on http://localhost:3000..."
print_info "The application will proxy frontend assets from Vite"
echo ""
print_info "Available at:"
print_info "  🌐 Application: http://localhost:3000"
print_info "  ⚡ Vite HMR:    http://localhost:5173"
echo ""
print_info "Press Ctrl+C to stop both servers"
echo ""

# Start morbo in foreground so we can see the output
carton exec -- morbo -l 'http://*:3000' app.pl &
MORBO_PID=$!

# Wait for morbo to exit or be killed
wait $MORBO_PID

cleanup