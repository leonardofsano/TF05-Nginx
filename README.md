# TF04 - E-commerce com Load Balancer Avançado

## Aluno
- **Nome:** [Leonardo Frazão Sano]
- **RA:** [6324073]
- **Curso:** Análise e Desenvolvimento de Sistemas - UniFAAT
- **Disciplina:** Implementação de Software
- **Aula:** 04 - Servidores Web e Configuração de Ambiente
- **Data:** [25/03/2026]

## 📋 Resumo

Sistema de e-commerce completo com Nginx como load balancer avançado, demonstrando:
- Distribuição inteligente de carga com algoritmo **least_conn**
- Alta disponibilidade com **3 instâncias backend** e failover automático
- Segurança com **SSL/TLS** e **rate limiting**
- Monitoramento com logs detalhados

## 🏗️ Arquitetura

```
┌─────────────────────────────────────────────────────────┐
│                     Cliente (HTTPS)                      │
└──────────────────────────┬──────────────────────────────┘
                           │ Port 443
                    ┌──────▼─────┐
                    │   Nginx     │
                    │ Load        │
                    │ Balancer    │
                    └──────┬──────┘
        ┌───────────────────┼───────────────────┐
        │                   │                   │
   ┌────▼──┐            ┌──▼───┐           ┌──▼───┐
   │Backend1│            │Backend2│          │Backend3│
   │:5001   │            │:5002   │          │:5003   │
   │Instance1│           │Instance2│         │Instance3│
   └────────┘            └────────┘          └────────┘
        │                   │                   │
        └───────────────────┼───────────────────┘
                           │
                    ┌──────▼─────┐
                    │ PostgreSQL  │
                    │ (opcional)  │
                    └─────────────┘
```

## ✨ Funcionalidades Implementadas

### 1. Load Balancer Nginx (1 ponto)
- ✅ **Algoritmo least_conn**: Distribui requisições baseado em conexões ativas
- ✅ **Health Checks**: Verifica saúde das instâncias a cada 30 segundos
- ✅ **Failover Automático**: Desativa instâncias com problemas
- ✅ **SSL/TLS**: Certificado auto-assinado (válido por 365 dias)
- ✅ **Rate Limiting**: 
  - Geral: 10 req/s
  - API: 30 req/s
- ✅ **Logs Detalhados**: Inclui upstream, status e tempo de resposta
- ✅ **Compressão Gzip**: Reduz tráfego de dados
- ✅ **Virtual Hosts**: Frontend, API, Nginx Status

### 2. Alta Disponibilidade (0,25 pontos)
- ✅ **3 Instâncias Backend**:
  - Backend1 (Port 5001) - Carga média (50%)
  - Backend2 (Port 5002) - Carga leve (30%)
  - Backend3 (Port 5003) - Carga pesada (70%)
- ✅ **Failover Transparente**: Requisições redirecionadas automaticamente
- ✅ **Distribuição Visível**: Cada resposta inclui instance_id

### 3. Qualidade Técnica (0,25 pontos)
- ✅ **Documentação Completa**: README.md + nginx-config.md + load-balancing.md
- ✅ **Virtual Hosts Configurados**: Frontend, API, Status
- ✅ **Monitoramento**:
  - Endpoint `/nginx-status` com métricas
  - Endpoint `/health` para verificações
  - Logs estruturados com timestamps

## 🚀 Como Executar

### Pré-requisitos
```bash
# Windows (WSL2) ou Linux
- Docker Desktop instalado
- Docker Compose (v1.29+)
- Git
- ~2GB de espaço em disco
```

### Instalação e Execução

1. **Clone o repositório** (ou navegue até a pasta)
```bash
cd TF04
```

2. **Gerar certificados SSL**
```bash
# Linux/Mac
bash scripts/generate-ssl.sh

# Windows (WSL)
bash scripts/generate-ssl.sh
```

3. **Iniciar todos os serviços**
```bash
docker-compose up -d --build
```

4. **Verificar status**
```bash
docker-compose ps
```

## 🌐 Acessar o Sistema

| **Componente** | **URL** | **Notas** |
|-----------|-----|-------|
| **Frontend** | https://localhost | Loja virtual |
| **API** | https://localhost/api | Requisições backend |
| **Nginx Status** | https://localhost/nginx-status | Métricas do LB |
| **Health Check** | https://localhost/health | Status do sistema |

**Nota:** Certificado é self-signed. Aceite o aviso do navegador.

## 📊 Endpoints da API

### Health Check
```bash
GET /api/health
Resposta: { "status": "healthy", "instance_id": 1 }
```

### Info (Qual instância processou)
```bash
GET /api/info
Resposta: {
  "instance_id": 1,
  "hostname": "backend1",
  "port": 5001,
  "timestamp": "2026-03-25T10:30:00"
}
```

### Lista de Produtos
```bash
GET /api/produtos
Resposta: { 
  "instance_id": 1,
  "produtos": [...],
  "total": 6
}
```

### Process (POST)
```bash
POST /api/process
Body: { "data": "test" }
Resposta: {
  "status": "success",
  "instance_id": 1,
  "processing_time": "0.5s"
}
```

### Test Headers
```bash
GET /api/test-headers
Mostra: headers forwarded pelo Nginx
```

## 🧪 Testando Load Balancing

### Teste 1: Distribuição de Carga
```bash
# Ver qual instância processa cada requisição
for i in {1..6}; do
  curl -s https://localhost/api/info -k | grep instance_id
done

# Esperado: Ver alternância entre instâncias 1, 2, 3
```

### Teste 2: Failover Automático
```bash
# Terminal 1 - Monitorar logs
docker-compose logs -f nginx

# Terminal 2 - Parar uma instância
docker stop tf05-backend1

# Terminal 3 - Testar requisições
for i in {1..5}; do
  curl -s https://localhost/api/info -k | grep instance_id
done

# Esperado: Apenas instâncias 2 e 3 responderão
```

### Teste 3: Rate Limiting
```bash
# Fazer 50 requisições rápidas
for i in {1..50}; do
  curl -s https://localhost/api/info -k | head -1
done

# Esperado: Algumas requisições retornarão status 429 (Too Many Requests)
```

### Teste 4: Verificar Headers
```bash
curl -v https://localhost/api/test-headers -k 2>&1 | grep "X-"

# Esperado: Ver headers:
# X-Forwarded-For: seu IP
# X-Forwarded-Proto: https
# X-Real-IP: seu IP
# X-Request-ID: uuid gerado
```

## 📋 Estrutura de Diretórios

```
TF04/
├── README.md                          # Este arquivo
├── docker-compose.yml                 # Orquestração de containers
├── nginx/
│   ├── nginx.conf                     # Configuração principal
│   ├── conf.d/
│   │   └── load-balancer.conf         # Configuração do load balancer
│   └── ssl/
│       ├── cert.pem                   # Certificado SSL (gerado)
│       └── key.pem                    # Chave privada (gerado)
├── frontend/
│   ├── Dockerfile
│   ├── index.html                     # Home page
│   ├── produtos.html                  # Catálogo
│   ├── carrinho.html                  # Carrinho (demo)
│   └── css/
│       └── style.css                  # Estilos
├── backend/
│   ├── Dockerfile
│   ├── app.py                         # API Flask
│   ├── config.py                      # Configurações
│   └── requirements.txt                # Dependências Python
├── scripts/
│   ├── generate-ssl.sh                # Gera certificados SSL
│   └── manage.sh                      # Script de gerenciamento
└── docs/
    ├── nginx-config.md                # Documentação Nginx
    └── load-balancing.md              # Guia de load balancing
```

## 🔧 Comandos Úteis

### Gerenciamento
```bash
# Iniciar serviços
docker-compose up -d

# Parar serviços
docker-compose down

# Ver logs
docker-compose logs -f nginx
docker-compose logs -f backend1

# Status dos containers
docker-compose ps

# Reiniciar um serviço
docker-compose restart backend1
```

### Testes
```bash
# Teste de carga simples
ab -n 100 -c 10 https://localhost/ -k

# Teste com curl
curl -v https://localhost/api/info -k

# Ver headers recebidos pelo backend
curl -v https://localhost/api/test-headers -k
```

### Limpeza
```bash
# Remover containers e volumes
docker-compose down -v

# Limpar logs
rm -rf logs/*

# Remover certificados (para regenerar)
rm -rf nginx/ssl/
```

## 📚 Documentação Adicional

Veja os arquivos:
- [nginx-config.md](docs/nginx-config.md) - Detalhes das configurações Nginx
- [load-balancing.md](docs/load-balancing.md) - Guia de load balancing

## 🔐 Segurança

- ✅ HTTPS/TLS obrigatório (redirecionamento HTTP→HTTPS)
- ✅ Rate limiting para proteção contra DDoS
- ✅ Headers de segurança (X-Frame-Options, X-Content-Type-Options)
- ✅ Validação de entrada no backend
- ✅ Logs detalhados para auditoria

## 📊 Monitoramento

### Verificar Logs
```bash
# Nginx access log
docker-compose logs nginx | grep "upstream:"

# Backend logs
docker-compose logs backend1
```

### Métricas
```bash
# Status do Nginx (localhost somente)
curl http://localhost/nginx-status -k
```

## 🐛 Troubleshooting

### Certificado SSL inválido
```bash
# Regenerar certificados
rm -rf nginx/ssl/
bash scripts/generate-ssl.sh
docker-compose restart nginx
```

### Porta já em uso
```bash
# Verificar qual processo está usando a porta
lsof -i :443
# Matar o processo
kill -9 <PID>
```

### Container não inicia
```bash
# Ver logs de erro
docker-compose logs backend1

# Verificar saúde
docker inspect tf05-backend1
```

### Load balancing não funciona
```bash
# Verificar upstream
curl -s https://localhost/api/info -k | grep instance_id
# Repetir 10 vezes, deve variar entre 1, 2, 3

# Verificar health check
docker-compose exec nginx curl -s http://backend1:5001/api/health
```

## 📝 Critérios de Avaliação

### Configuração Nginx (1 ponto)
- [x] Load balancer funcionando
- [x] Health checks configurados
- [x] Logs com upstream info
- [x] SSL configurado
- [x] Rate limiting implementado

### Alta Disponibilidade (0,25 pontos)
- [x] 3 instâncias backend rodando
- [x] Failover automático
- [x] Distribuição de carga visível

### Qualidade Técnica (0,25 pontos)
- [x] Configurações bem documentadas
- [x] Virtual hosts configurados
- [x] Monitoramento implementado

## 🎯 Pontuação Total: 1,5 pontos

## 📞 Notas Adicionais

- Este projeto usa certificados self-signed (apenas para desenvolvimento)
- Em produção, use certificados válidos (Let's Encrypt)
- O algoritmo least_conn é ideal para APIs com diferença de tempo de processamento
- Health checks são essenciais para detectar falhas rapidamente
- Rate limiting protege o sistema contra abuso

## 📄 Referências

- [Nginx Official Documentation](https://nginx.org/en/docs/)
- [Docker Compose Reference](https://docs.docker.com/compose/compose-file/)
- [Flask Documentation](https://flask.palletsprojects.com/)
- [SSL/TLS Best Practices](https://wiki.mozilla.org/Security/Server_Side_TLS)

---

**Desenvolvido para:** UniFAAT - Análise e Desenvolvimento de Sistemas  
**Disciplina:** Implementação de Software  
**Data:** Março/2026  
**Professor:** Alexandre Tavares
