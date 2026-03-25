# 🚀 GUIA RÁPIDO - TF04 Nginx Avançado

## ⚡ Iniciar em 3 passos

```bash
# 1. Gerar certificados SSL
bash scripts/generate-ssl.sh

# 2. Iniciar todos os serviços
docker-compose up -d --build

# 3. Acessar no navegador
https://localhost
```

## 📱 URLs Principais

| O quê | URL |
|------|-----|
| Loja Virtual | https://localhost |
| API Backend | https://localhost/api/info |
| Status Nginx | https://localhost/nginx-status |
| Health Check | https://localhost/health |

---

## 🧪 Testes Essenciais

### Teste 1: Load Balancing Funciona?
```bash
# Fazer 6 requisições e ver instâncias diferentes
for i in {1..6}; do
  curl -s https://localhost/api/info -k | grep instance_id
done
```
**Esperado:** Ver Backend 1, 2, 3 alternando

### Teste 2: Failover Automático?
```bash
# Terminal 1: Parar um backend
docker stop tf05-backend1

# Terminal 2: Testar
for i in {1..3}; do
  curl -s https://localhost/api/info -k | grep instance_id
done
```
**Esperado:** Apenas Backend 2 e 3

### Teste 3: Rate Limiting?
```bash
# 100 requisições muito rápidas
for i in {1..100}; do
  curl -s https://localhost/api/info -k | head -1
done

# Ver se teve 429 (Too Many Requests)
```
**Esperado:** Alguns erros 429

### Teste 4: SSL Funciona?
```bash
# Com validação (vai avisar)
curl https://localhost/api/info

# Sem validação (funciona)
curl -k https://localhost/api/info
```
**Esperado:** Aceitar conexão HTTPS

---

## 📊 Monitoramento

```bash
# Ver status dos containers
docker-compose ps

# Ver logs do Nginx
docker-compose logs -f nginx

# Ver logs da API
docker-compose logs -f backend1

# Status do sistema
curl http://localhost/nginx-status -k
```

---

## 🛑 Parar Sistema

```bash
docker-compose down
```

---

## 🏗️ Estrutura Criada

```
TF04/
├── nginx/                    # Configurações Nginx
│   ├── nginx.conf           # Config principal
│   ├── conf.d/
│   │   └── load-balancer.conf
│   └── ssl/                 # Certificados (gerados)
│
├── frontend/                # Loja virtual (HTML/CSS)
│   ├── index.html
│   ├── produtos.html
│   ├── carrinho.html
│   └── css/style.css
│
├── backend/                 # API Python (Flask)
│   ├── app.py              # Aplicação
│   ├── config.py           # Configurações
│   ├── requirements.txt     # Dependências
│   └── Dockerfile          # Build
│
├── scripts/                 # Scripts úteis
│   ├── generate-ssl.sh     # Gera certificados
│   ├── manage.sh           # Gerenciador do projeto
│   └── start.sh            # Inicialização automática
│
├── docs/                    # Documentação
│   ├── nginx-config.md     # Config detalhada
│   └── load-balancing.md   # Guia de load balancing
│
├── docker-compose.yml      # Orquestração Docker
└── README.md               # Documentação completa
```

---

## ✅ Requisitos Atendidos

### ✅ Load Balancer Avançado (1 ponto)
- least_conn para distribuição
- Health checks automáticos
- Failover transparente
- Logs com upstream info
- Rate limiting:
  - General: 10 req/s
  - API: 30 req/s
- SSL/TLS ativado
- Gzip compression
- Virtual hosts

### ✅ Alta Disponibilidade (0,25 pontos)
- 3 instâncias backend (5001, 5002, 5003)
- Failover automático
- Distribuição de carga visível

### ✅ Qualidade Técnica (0,25 pontos)
- Documentação completa (README.md + docs/)
- Virtual hosts configurados
- Monitoramento (endpoint /status, logs)

---

## 🔧 Troubleshooting Rápido

| Problema | Solução |
|----------|---------|
| Porta 443 já em uso | `lsof -i :443` depois `kill -9 <PID>` |
| Certificado SSL inválido | `rm -rf nginx/ssl/ && bash scripts/generate-ssl.sh` |
| Container não inicia | `docker-compose logs backend1` |
| Load balancing não funciona | `docker-compose ps` (verificar 3 backends rodando) |
| Health check falho | `docker-compose exec backend1 curl http://localhost:5001/api/health` |

---

## 📤 Submeter para Professor

1. Pasta TF04/ com toda estrutura
2. README.md preenchido com:
   - [ ] Seu nome completo
   - [ ] Seu RA
   - [ ] Data de entrega
3. Todos os testes passando
4. Certificados SSL gerados
5. Git commit com histórico

---

**Pronto para começar? Execute:**
```bash
bash scripts/start.sh
```

---

*TF04 - Nginx Avançado • UniFAAT • 2026*
