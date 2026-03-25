# Dockerfile do Nginx Load Balancer
# Build completo com todas as configurações

FROM nginx:alpine

# Instalar utilitários
RUN apk add --no-cache openssl curl

# Copiar configurações
COPY nginx/nginx.conf /etc/nginx/
COPY nginx/conf.d/ /etc/nginx/conf.d/
COPY nginx/.htpasswd /etc/nginx/

# Criar diretórios
RUN mkdir -p /var/cache/nginx /var/log/nginx

# Copiar frontend estático
COPY frontend/ /usr/share/nginx/html/frontend/
COPY admin/ /usr/share/nginx/html/admin/

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f -k https://localhost/health || exit 1

# Expor portas
EXPOSE 80 443

# Executar Nginx
CMD ["nginx", "-g", "daemon off;"]
