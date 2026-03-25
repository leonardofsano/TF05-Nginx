#!/bin/bash

# Script para gerenciar o projeto TF04 Nginx

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

function print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

function print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

function print_error() {
    echo -e "${RED}✗ $1${NC}"
}

function print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

case "$1" in
    build)
        print_header "Construindo imagens Docker"
        docker-compose build --no-cache
        print_success "Build concluído"
        ;;
    
    up)
        print_header "Iniciando serviços"
        docker-compose up -d --build
        print_success "Serviços iniciados"
        sleep 5
        echo ""
        docker-compose ps
        ;;
    
    down)
        print_header "Parando serviços"
        docker-compose down
        print_success "Serviços parados"
        ;;
    
    logs)
        print_header "Logs do Nginx"
        docker-compose logs -f nginx
        ;;
    
    logs-backend)
        print_header "Logs do Backend"
        docker-compose logs -f backend1 backend2 backend3
        ;;
    
    ps)
        print_header "Status dos serviços"
        docker-compose ps
        ;;
    
    test-lb)
        print_header "Teste de Load Balancing"
        print_info "Distribuindo 10 requisições entre as instâncias..."
        for i in {1..10}; do
            echo -n "Requisição $i: "
            curl -s https://localhost/api/info -k | grep -oP '"instance_id":\K[0-9]+'
        done
        ;;
    
    test-failover)
        print_header "Teste de Failover"
        print_info "Verificando instâncias disponíveis..."
        docker-compose ps
        echo ""
        read -p "Digite o nome do container para simular falha (ex: tf05-backend1): " container
        if docker ps | grep -q "$container"; then
            print_info "Parando $container..."
            docker stop "$container"
            sleep 2
            print_info "Testando load balancer..."
            for i in {1..5}; do
                echo -n "Requisição $i: "
                curl -s https://localhost/api/info -k | grep -oP '"instance_id":\K[0-9]+'
            done
            print_info "Reiniciando $container..."
            docker start "$container"
            print_success "Failover test concluído"
        else
            print_error "Container não encontrado"
        fi
        ;;
    
    clean)
        print_header "Limpando dados"
        docker-compose down -v
        rm -rf logs/*
        print_success "Limpeza concluída"
        ;;
    
    status)
        print_header "Status do Sistema"
        echo ""
        print_info "Nginx Load Balancer:"
        curl -s https://localhost/nginx-status -k 2>/dev/null | head -5 || echo "  (Indisponível)"
        echo ""
        print_info "Health Check:"
        curl -s https://localhost/health -k 2>/dev/null || echo "  (Indisponível)"
        ;;
    
    *)
        echo "Uso: $0 {build|up|down|logs|logs-backend|ps|test-lb|test-failover|clean|status}"
        echo ""
        echo "Comandos:"
        echo "  build         - Construir imagens Docker"
        echo "  up            - Iniciar todos os serviços"
        echo "  down          - Parar todos os serviços"
        echo "  logs          - Ver logs do Nginx"
        echo "  logs-backend  - Ver logs do Backend"
        echo "  ps            - Ver status dos containers"
        echo "  test-lb       - Testar distribuição de carga"
        echo "  test-failover - Testar failover automático"
        echo "  clean         - Limpar dados e volumes"
        echo "  status        - Ver status do sistema"
        exit 1
        ;;
esac
