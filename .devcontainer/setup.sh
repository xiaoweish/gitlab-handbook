#!/bin/bash

set -e

echo "🚀 Setting up GitLab Handbook development environment..."

# Install project dependencies
echo "📦 Installing project dependencies..."
npm install

# Initialize Hugo modules
echo "🏗️  Initializing Hugo modules..."
hugo mod get

echo "✅ Development environment setup complete!"
echo ""
echo "🎯 Quick start commands:"
echo "  make view          - Start Hugo development server"
echo "  make build         - Build the site"
echo "  make lint          - Run linting checks"
echo "  make sync-data     - Sync data files"
echo ""
echo "🌐 Starting Hugo development server..."
echo "The site will be available at http://localhost:1313"
