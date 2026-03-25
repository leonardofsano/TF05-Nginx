#!/bin/bash

# Script para gerar certificados SSL self-signed para desenvolvimento

set -e

echo "🔐 Gerando certificados SSL self-signed..."

# Criar diretório se não existir
mkdir -p nginx/ssl

# Verificar se certificados já existem
if [ -f "nginx/ssl/cert.pem" ] && [ -f "nginx/ssl/key.pem" ]; then
    echo "⚠️  Certificados já existem em nginx/ssl/"
    read -p "Deseja regenerar? (s/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        echo "✓ Usando certificados existentes"
        exit 0
    fi
    rm -f nginx/ssl/cert.pem nginx/ssl/key.pem
fi

# Gerar certificado auto-assinado válido por 365 dias
openssl req -x509 -newkey rsa:2048 -keyout nginx/ssl/key.pem -out nginx/ssl/cert.pem \
    -days 365 -nodes \
    -subj "/C=BR/ST=SP/L=Sao Paulo/O=UniFAAT/OU=TechShop/CN=localhost"

# Definir permissões
chmod 600 nginx/ssl/key.pem
chmod 644 nginx/ssl/cert.pem

echo "✅ Certificados SSL gerados com sucesso!"
echo "   Localização: nginx/ssl/"
echo "   - Certificado: cert.pem"
echo "   - Chave privada: key.pem"
echo "   - Válido por: 365 dias"
echo ""
echo "⚠️  AVISO: Este é um certificado auto-assinado para DESENVOLVIMENTO apenas!"
echo "   Navegadores mostrarão avisos de segurança. Isso é normal."
