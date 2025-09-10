#!/bin/bash

set -e

echo "🚀 Setting up InertiaTest development environment..."
echo ""

# Check if we're in the right directory
if [ ! -f "cpanfile" ] || [ ! -f "app.pl" ]; then
    echo "❌ Error: Please run this script from the inertia-mojo root directory"
    exit 1
fi

# Install Perl dependencies with Carton
echo "📦 Installing Perl dependencies with Carton..."
if ! command -v carton &> /dev/null; then
    echo "Installing Carton globally..."
    cpan install Carton
fi

carton install --deployment
echo "✅ Perl dependencies installed"
echo ""

# Install Node.js dependencies
echo "📦 Installing Node.js dependencies..."
cd client

if ! command -v npm &> /dev/null; then
    echo "❌ Error: npm not found. Please install Node.js first."
    echo "   Visit: https://nodejs.org/"
    exit 1
fi

npm install
echo "✅ Node.js dependencies installed"
echo ""

# Build frontend assets
echo "🔨 Building frontend assets..."
npm run build
echo "✅ Frontend assets built"
echo ""

cd ..

# Make scripts executable
chmod +x script/*.sh

echo "🎉 Setup complete!"
echo ""
echo "To start development:"
echo "  ./script/dev.sh"
echo ""
echo "To run tests:"
echo "  carton exec -- prove -l t/"
echo ""
echo "To run the app in production mode:"
echo "  carton exec -- ./app.pl daemon"
echo ""