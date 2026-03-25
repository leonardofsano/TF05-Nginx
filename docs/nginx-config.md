# Configuração Avançada do Nginx

## 1. Upstream Load Balancing

### Algoritmo least_conn
```nginx
upstream backend_servers {
    least_conn;
    server backend1:5001 max_fails=3 fail_timeout=30s;
    server backend2:5002 max_fails=3 fail_timeout=30s;
    server backend3:5003 max_fails=3 fail_timeout=30s;
    keepalive 32;
}
```

**Características:**
- **least_conn**: Roteia para servidor com menos conexões ativas
- **max_fails**: Máximo de falhas antes de marcar como down
- **fail_timeout**: Tempo antes de tentar reconectar
- **keepalive**: Pool de conexões reutilizáveis

### Por que least_conn?
- Ideal quando APIs têm tempos de processamento variáveis
- Melhor distribuição que round-robin em cenários reais
- Reduz latência média do sistema

## 2. Health Checks

### Configuração
```nginx
server backend1:5001 max_fails=3 fail_timeout=30s;
```

**Fluxo:**
1. Nginx tenta proxy a requisição
2. Se falha 3 vezes em 30 segundos → marca como DOWN
3. Continua tentando reconectar a cada 30s
4. Quando servidor responde → marca como UP novamente

### Monitoramento
```bash
# Verificar status dos upstreams
curl http://localhost/nginx-status

# Ver qual instância responde
curl https://localhost/api/info -k
```

## 3. Rate Limiting

### Configuração
```nginx
limit_req_zone $binary_remote_addr zone=api:10m rate=30r/s;
location /api/ {
    limit_req zone=api burst=50 nodelay;
    proxy_pass http://backend_servers;
}
```

**Parâmetros:**
- **$binary_remote_addr**: Agrupa por IP do cliente
- **zone=api:10m**: 10MB de memória para rastrear
- **rate=30r/s**: Limite de 30 requisições por segundo
- **burst=50**: Permite até 50 requisições em fila
- **nodelay**: Rejeita imediatamente ao exceder

### Zonas Implementadas
| Zona | Limite | Uso |
|------|--------|-----|
| general | 10 r/s | Frontend estático |
| api | 30 r/s | API backend |
| strict | 5 r/s | Admin panel |

## 4. SSL/TLS Configuration

### Certificado Self-Signed
```bash
openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem \
    -days 365 -nodes \
    -subj "/C=BR/ST=SP/L=Sao Paulo/O=UniFAAT/CN=localhost"
```

### Configuração HTTPS
```nginx
server {
    listen 443 ssl http2;
    ssl_certificate /etc/nginx/ssl/cert.pem;
    ssl_certificate_key /etc/nginx/ssl/key.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
}
```

### Redirecionamento HTTP→HTTPS
```nginx
server {
    listen 80;
    location / {
        return 301 https://$host$request_uri;
    }
}
```

## 5. Proxy Headers

### Headers Essenciais
```nginx
proxy_set_header Host $host;
proxy_set_header X-Real-IP $remote_addr;
proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
proxy_set_header X-Forwarded-Proto $scheme;
proxy_set_header X-Request-ID $request_id;
```

### Por que são importantes?
- **Host**: Backend sabe qual host foi requisitado
- **X-Real-IP**: Backend vê IP verdadeiro do cliente
- **X-Forwarded-For**: Chain de IPs para debugging
- **X-Forwarded-Proto**: Backend sabe se foi HTTPS
- **X-Request-ID**: Rastreamento distribuído

### Verificar Headers
```bash
curl https://localhost/api/test-headers -k | jq
```

## 6. Timeout Configurations

```nginx
proxy_connect_timeout 10s;  # Conectar ao backend
proxy_send_timeout 30s;      # Enviar requisição
proxy_read_timeout 30s;      # Receber resposta
proxy_request_buffering off; # Stream sem buffering
```

### Considerações
- Não muito curto (rejeita requisições lentas)
- Não muito longo (usa muita memória)
- Padrão: 30s para APIs é razoável

## 7. Gzip Compression

```nginx
gzip on;
gzip_vary on;
gzip_min_length 1000;
gzip_types text/plain text/css application/json;
```

**Benefícios:**
- Reduz tráfego em até 80% para texto/JSON
- Processador gasto vs banda economizada

**Trade-offs:**
- CPU maior no proxy
- Melhor latência para clientes

## 8. Log Format Customizado

```nginx
log_format main '$remote_addr [$time_local] "$request" '
                '$status $body_bytes_sent '
                'upstream: $upstream_addr '
                'upstream_status: $upstream_status '
                'rt=$request_time urt=$upstream_response_time';
```

**Campos úteis:**
- **$upstream_addr**: Qual backend processou
- **$upstream_status**: Status do backend
- **$request_time**: Tempo total
- **$upstream_response_time**: Tempo do backend

### Exemplo Log
```
192.168.1.100 [25/Mar/2026 10:30:15] "GET /api/info HTTP/1.1" 200 256
upstream: 172.17.0.3:5001 upstream_status: 200 rt=0.005 urt=0.003
```

## 9. Estratégias de Load Balancing

### Round Robin (padrão)
```nginx
upstream backend {
    server backend1:5001;
    server backend2:5002;
    server backend3:5003;
}
```
- Simples, distribuição igual
- Problema: ignora carga real

### Least Connections (implementado)
```nginx
upstream backend {
    least_conn;
    server backend1:5001;
    server backend2:5002;
    server backend3:5003;
}
```
- Adapta a distribuição real
- Ideal para APIs variáveis

### IP Hash
```nginx
upstream backend {
    ip_hash;
    server backend1:5001;
    server backend2:5002;
    server backend3:5003;
}
```
- Mesma sessão → mesmo servidor
- Problema: distribuição desigual

### Weighted Round Robin
```nginx
upstream backend {
    server backend1:5001 weight=3;
    server backend2:5002 weight=1;
    server backend3:5003 weight=1;
}
```
- Backend1 recebe 3x mais requisições
- Útil para servidores com capacidades diferentes

## 10. Failover e Redundância

### Configuração
```nginx
server backend1:5001 backup;  # Ultra-fallback
server backend2:5002 down;     # Desabilitado
server backend3:5003 max_fails=3 fail_timeout=30s;
```

**Estados:**
- **up**: Normal
- **down**: Desabilitado (manual)
- **backup**: Só usado se todos falham
- **fail_timeout**: Tempo de espera para retry

### Monitoramento
```bash
# Ver upstreams e status
watch -n 1 "curl -s http://localhost/nginx-status"

# Logs de erro
tail -f /var/log/nginx/error.log
```

## 11. Security Headers

```nginx
add_header Strict-Transport-Security "max-age=31536000" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-Frame-Options "DENY" always;
add_header X-XSS-Protection "1; mode=block" always;
add_header Referrer-Policy "strict-origin-when-cross-origin" always;
```

**Benefícios:**
- Previne HTTPS downgrade
- Bloqueia type confusion
- Impede clickjacking
- Mitiga XSS

## 12. Buffering Strategy

```nginx
proxy_buffering on;
proxy_buffer_size 4k;
proxy_buffers 8 4k;
proxy_busy_buffers_size 8k;
```

**Quando usar:**
- **ON**: Resposta lenta (lê tudo do backend antes)
- **OFF**: Streaming (passa tudo direto)

**Problema:** Usar buffering grande com muitos clientes = memória alta

## 13. Virtual Hosts

```nginx
# Frontend
location / {
    root /usr/share/nginx/html;
}

# API
location /api/ {
    proxy_pass http://backend_servers;
}

# Admin
location /admin/ {
    auth_basic "Admin";
    proxy_pass http://backend_servers;
}

# Nginx Status
location /nginx-status {
    stub_status on;
    allow 127.0.0.1;
    deny all;
}
```

## 14. Performance Tuning

### Worker Processes
```nginx
worker_processes auto;  # Número de CPUs
```

### Connections
```nginx
events {
    worker_connections 1024;  # Conexões por worker
}
```

### Keepalive
```nginx
keepalive_timeout 65;
tcp_nopush on;     # Não fragmentar pacotes
tcp_nodelay on;    # Enviar logo (melhor latência)
```

## 15. Monitoramento e Debugging

### Ver requests
```bash
tail -f /var/log/nginx/access.log
```

### Ver erros
```bash
tail -f /var/log/nginx/error.log
```

### Status do Nginx
```bash
curl http://localhost/nginx-status
```

### Testar configuração
```bash
nginx -t
```

### Reload sem downtime
```bash
nginx -s reload
```

---

**Desenvolvido para TF04 - UniFAAT**
