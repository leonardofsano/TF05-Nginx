#!/bin/bash

# Script para validar integridade de todas as necessidades do TF04

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}Validação de Integridade - TF04 Nginx Avançado${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo ""

PASS=0
TOTAL=0

# Função para validar arquivo
check_file() {
    TOTAL=$((TOTAL + 1))
    if [ -f "$1" ]; then
        echo -e "${GREEN}✓${NC} $1"
        PASS=$((PASS + 1))
    else
        echo -e "${RED}✗${NC} $1 (NÃO ENCONTRADO)"
    fi
}

# Função para validar diretório
check_dir() {
    TOTAL=$((TOTAL + 1))
    if [ -d "$1" ]; then
        echo -e "${GREEN}✓${NC} $1/"
        PASS=$((PASS + 1))
    else
        echo -e "${RED}✗${NC} $1/ (NÃO ENCONTRADO)"
    fi
}

# Validar diretórios
echo -e "${YELLOW}Diretórios:${NC}"
check_dir "nginx"
check_dir "nginx/conf.d"
check_dir "nginx/ssl"
check_dir "frontend"
check_dir "frontend/css"
check_dir "backend"
check_dir "admin"
check_dir "admin/css"
check_dir "scripts"
check_dir "docs"
echo ""

# Validar arquivos Nginx
echo -e "${YELLOW}Configurações Nginx:${NC}"
check_file "nginx/nginx.conf"
check_file "nginx/conf.d/load-balancer.conf"
check_file "nginx/.htpasswd"
echo ""

# Validar Frontend
echo -e "${YELLOW}Frontend:${NC}"
check_file "frontend/index.html"
check_file "frontend/produtos.html"
check_file "frontend/carrinho.html"
check_file "frontend/css/style.css"
echo ""

# Validar Backend
echo -e "${YELLOW}Backend:${NC}"
check_file "backend/app.py"
check_file "backend/config.py"
check_file "backend/requirements.txt"
check_file "backend/Dockerfile"
echo ""

# Validar Admin
echo -e "${YELLOW}Admin Panel:${NC}"
check_file "admin/dashboard.html"
check_file "admin/css/admin.css"
check_file "admin/Dockerfile"
echo ""

# Validar Scripts
echo -e "${YELLOW}Scripts:${NC}"
check_file "scripts/generate-ssl.sh"
check_file "scripts/manage.sh"
check_file "scripts/start.sh"
echo ""

# Validar Docs
echo -e "${YELLOW}Documentação:${NC}"
check_file "README.md"
check_file "QUICKSTART.md"
check_file "docs/nginx-config.md"
check_file "docs/load-balancing.md"
echo ""

# Validar Docker
echo -e "${YELLOW}Docker:${NC}"
check_file "docker-compose.yml"
check_file "Dockerfile"
check_file ".gitignore"
echo ""

# Resultados
echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo "Validação: $PASS/$TOTAL arquivos OK"

if [ $PASS -eq $TOTAL ]; then
    echo -e "${GREEN}✓ Todos os arquivos presentes!${NC}"
    echo ""
    echo -e "${YELLOW}Próximos passos:${NC}"
    echo "1. bash scripts/generate-ssl.sh"
    echo "2. docker-compose up -d --build"
    echo "3. Abrir https://localhost"
    exit 0
else
    echo -e "${RED}✗ Alguns arquivos faltam!${NC}"
    exit 1
fi
