#!/bin/bash

# Script de início rápido para TF04

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}"
echo "╔════════════════════════════════════════════════════════╗"
echo "║     TF04 - E-commerce com Load Balancer Nginx         ║"
echo "║     Análise e Desenvolvimento de Sistemas - UniFAAT    ║"
echo "╚════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Verificar Docker
if ! command -v docker &> /dev/null; then
    echo -e "${RED}✗ Docker não encontrado! Instale Docker Desktop.${NC}"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}✗ Docker Compose não encontrado! Instale Docker Compose.${NC}"
    exit 1
fi

echo -e "${YELLOW}ℹ Verificando pré-requisitos...${NC}"

# Gerar certificados SSL se não existirem
if [ ! -f "nginx/ssl/cert.pem" ] || [ ! -f "nginx/ssl/key.pem" ]; then
    echo -e "${YELLOW}ℹ Gerando certificados SSL...${NC}"
    bash scripts/generate-ssl.sh
fi

# Criar arquivo .htpasswd se não existir
if [ ! -f "nginx/.htpasswd" ]; then
    echo -e "${YELLOW}ℹ Criando arquivo de autenticação...${NC}"
    echo "admin:\$apr1\$k8K6nLEe\$JGHfHABNvNY8J7VnBfNgS/" > nginx/.htpasswd
fi

echo -e "${GREEN}✓ Todos os pré-requisitos OK${NC}"
echo ""

echo -e "${BLUE}Iniciando serviços Docker...${NC}"
echo ""

# Build e inicia
docker-compose up -d --build

# Aguardar inicialização
echo -e "${YELLOW}ℹ Aguardando inicialização dos serviços (30s)...${NC}"
for i in {1..30}; do
    echo -n "."
    sleep 1
done
echo ""

# Verificar se está rodando
if docker-compose ps | grep -q "Up"; then
    echo -e "${GREEN}✓ Serviços iniciados com sucesso!${NC}"
else
    echo -e "${RED}✗ Erro ao iniciar serviços${NC}"
    docker-compose logs
    exit 1
fi

echo ""
echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}Sistema de e-commerce rodando!${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo ""

echo "📍 Acessar:"
echo -e "  Frontend: ${YELLOW}https://localhost${NC} (ou http://localhost)"
echo -e "  API:      ${YELLOW}https://localhost/api/info${NC}"
echo -e "  Admin:    ${YELLOW}https://localhost/admin${NC}"
echo -e "             Usuário: admin | Senha: admin"
echo -e "  Status:   ${YELLOW}https://localhost/nginx-status${NC}"
echo ""

echo "🧪 Testes rápidos:"
echo -e "  Load Balancing:  ${YELLOW}./scripts/manage.sh test-lb${NC}"
echo -e "  Failover:        ${YELLOW}./scripts/manage.sh test-failover${NC}"
echo -e "  Logs:            ${YELLOW}./scripts/manage.sh logs${NC}"
echo ""

echo "⚠️  Nota: Certificado é self-signed. Aceite o aviso do navegador."
echo ""

echo "🛑 Para parar: docker-compose down"
echo ""
