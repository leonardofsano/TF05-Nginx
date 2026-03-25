# Guia Prático de Load Balancing

## O que é Load Balancing?

Load balancer é um componente que distribui requisições entre múltiplos servidores para:
- **Aumentar throughput**: Mais servidores = mais requisições/segundo
- **Melhorar latência**: Requisição vai para servidor com menos carga
- **Alta disponibilidade**: Se um cair, outros continuam
- **Escalabilidade**: Adicionar servidores dinamicamente

## Nginx como Load Balancer

### Vantagens
- ✅ Rápido (escrito em C)
- ✅ Leve (usa pouca memória)
- ✅ Confiável (usado em 50% dos sites)
- ✅ Simples configurar
- ✅ Gratuito e open-source

### Alternativas
- HAProxy (mais simples, performance similar)
- AWS Elastic Load Balancer (cloud)
- Azure Load Balancer (cloud)
- Google Cloud Load Balancer (cloud)

## Algoritmos de Distribuição

### 1. Round Robin (Padrão)
```
Requisição 1 → Server 1
Requisição 2 → Server 2
Requisição 3 → Server 3
Requisição 4 → Server 1 (recomeça)
```

**Quando usar:** Servidores idênticos, processamento uniforme
**Problema:** Ignora carga real do servidor

### 2. Least Connections (Implementado)
```
Server 1: 5 conexões ativas
Server 2: 2 conexões ativas  ← Nova requisição vai aqui
Server 3: 8 conexões ativas
```

**Quando usar:** Tempo de processamento variável
**Problema:** Não considera poder computacional diferente

### 3. IP Hash
```
Cliente 192.168.1.1 → Sempre Server 1
Cliente 192.168.1.2 → Sempre Server 2
Cliente 192.168.1.3 → Sempre Server 3
```

**Quando usar:** Sessões (cliente vê dados), cache local
**Problema:** Um cliente lento afeta um servidor inteiro

### 4. Weighted
```
Server 1 (poderoso): weight=3   → 60% das requisições
Server 2 (médio): weight=1      → 20%
Server 3 (fraco): weight=1      → 20%
```

**Quando usar:** Servidores com capacidades diferentes
**Problema:** Requer configuração manual

## Nosso Setup

```
┌─────────────────────────────────┐
│     Cliente (HTTPS:443)         │
└────────────────┬────────────────┘
                 │
        ┌────────▼────────┐
        │  Nginx (Port 443)│
        │  least_conn      │
        │  rate limit: 30r/s
        └────────┬────────┘
        ┌────────┴────────────┬────────────┐
        │                     │            │
   ┌────▼────┐           ┌────▼────┐  ┌──▼────┐
   │Backend1  │           │Backend2  │  │Backend3│
   │Port 5001 │           │Port 5002 │  │Port 5003
   │Carga 50% │           │Carga 30% │  │Carga 70%
   └──────────┘           └──────────┘  └────────┘
```

## Teste 1: Distribuição de Carga

### Teoria
Com least_conn, requisições vão para servidor com menos conexões.

### Prática
```bash
#!/bin/bash
echo "Testando distribuição de carga..."
for i in {1..6}; do
    echo -n "Requisição $i: Backend"
    curl -s https://localhost/api/info -k | grep -o '"instance_id":[0-9]' | cut -d: -f2
    sleep 0.2
done
```

### Esperado
```
Requisição 1: Backend 2  (least loaded)
Requisição 2: Backend 1  (now least loaded)
Requisição 3: Backend 3  (now least loaded)
Requisição 4: Backend 2  (round robin)
Requisição 5: Backend 1
Requisição 6: Backend 3
```

### Análise
- Distribuição ainda não é perfita pois requisições são muito rápidas
- Em produção com requisições lentas, verá melhor distribuição
- Segundo backend (Carga 30%) não fica tão carregado

## Teste 2: Failover Automático

### Teoria
Se um servidor cai, Nginx desvia para os outros.

### Prática
```bash
# Terminal 1 - Monitorar logs
docker-compose logs -f nginx

# Terminal 2 - Parar um servidor
docker stop tf05-backend1

# Terminal 3 - Testar
curl -s https://localhost/api/info -k | grep instance_id

# Esperado: Backend 2 ou Backend 3
# Nunca Backend 1 (está down)
```

### Verificar Health Check Output
```
upstream timed out (110: Connection timed out)
2026/03/25 10:30:15 [error] 12#12: *5 upstream server temporarily disabled...
```

Significa:
- Health check detectou Backend 1 como DOWN
- Automaticamente removido da rotação
- Nginx tenta reconectar a cada 30 segundos (fail_timeout)

## Teste 3: Rate Limiting

### Teoria
Nginx rejeita requisições acima do limite com status 429.

### Prática
```bash
# Fazer 100 requisições muito rápidas
for i in {1..100}; do
    curl -s https://localhost/api/info -k | head -1 | grep -o "[0-9][0-9][0-9]"
done | sort | uniq -c

# Esperado:
# Alguns 200 (OK)
# Alguns 429 (Too Many Requests)
```

### Rate Limits Configurados

| Zona | Limite | Burst | Teste |
|------|--------|-------|-------|
| general | 10 r/s | 20 | Frontend |
| api | 30 r/s | 50 | /api/* |
| strict | 5 r/s | 5 | /admin/* |

## Teste 4: Headers Forwarded

### Teoria
Backend precisa saber:
- IP real do cliente (não do Nginx)
- Se era HTTPS (não HTTP local)
- Qual servidor recebeu

### Prática
```bash
curl -v https://localhost/api/test-headers -k 2>&1 | grep "X-"
```

### Resposta
```json
{
  "X-Forwarded-For": "192.168.1.100",      ← IP do cliente
  "X-Forwarded-Proto": "https",              ← Era HTTPS
  "X-Forwarded-Host": "localhost",           ← Domain original
  "X-Real-IP": "192.168.1.100",              ← IP direto
  "X-Request-ID": "abc123def456",            ← Rastreamento único
  "remote_addr": "172.17.0.2"                ← IP do Nginx
}
```

**Por que importante?**
- Backend registra IP correto nos logs
- Backend sabe se era HTTPS (redirect a HTTP)
- X-Request-ID permite rastreamento distribuído

## Teste 5: SSL/TLS

### Verificar Certificado
```bash
# Ver detalhes
openssl x509 -in nginx/ssl/cert.pem -text -noout

# Ver validade
openssl x509 -in nginx/ssl/cert.pem -noout -dates
```

### Teste HTTPS
```bash
# Com validação (vai falhar, cert é self-signed)
curl https://localhost/api/info

# Sem validação (funciona)
curl -k https://localhost/api/info

# Ver certificado
curl -v https://localhost/api/info 2>&1 | grep "subject"
```

## Performance Tuning

### Métrica 1: Throughput (requisições/segundo)

```bash
# Teste com 100 requisições, 10 paralelas
ab -n 100 -c 10 https://localhost/api/info -k

# Esperado
Requests per second:    [X] #/sec (mean)
```

### Métrica 2: Latência

```bash
# Tempo desde requisição até resposta
time curl https://localhost/api/info -k

# Esperado: > 5ms, < 100ms é bom
```

### Métrica 3: Distribuição de Carga

```bash
# Ver quantas conexões cada servidor tem
watch -n 1 "docker-compose exec nginx netstat -an | grep ESTABLISHED | wc -l"
```

## Troubleshooting

### Problema: Sempre vai para o mesmo servidor
**Solução:** Verificar se algoritmo está como least_conn
```bash
grep "least_conn" nginx/conf.d/load-balancer.conf
```

### Problema: Failover não hibe
**Solução:** Verificar health check
```bash
docker-compose logs nginx | grep "timed out"
docker-compose logs backend1
```

### Problema: Rate limiting bloqueia requisições legítimas
**Solução:** Aumentar limite
```
Antes: rate=30r/s burst=50
Depois: rate=50r/s burst=100
```

### Problema: Certificado SSL válido é importante?
**Resposta:** Não para desenvolvimento, sim para produção
- Desenvolvimento: self-signed OK
- Produção: use Let's Encrypt (gratuito)

## Monitoramento em Produção

### Ferramentas
- **Prometheus** = Coleta métricas
- **Grafana** = Visualiza dashboards
- **ELK** = Elasticsearch, Logstash, Kibana para logs
- **New Relic** = APM completo

### Métricas Importantes
```
- Requisições por segundo (throughput)
- Latência p50, p95, p99 (performance)
- Taxa de erro (5xx status)
- Uptime dos upstreams (availability)
- Taxa de uso de CPU/memória
```

### Alertas
```
- Se qualquer upstream fica DOWN → Alerta CRITICAL
- Se latência > 1s → Alerta WARNING
- Se taxa de erro > 1% → Alerta WARNING
- Se uso de bandwidth > 80% → Alerta INFO
```

## Cenários Reais

### Cenário 1: Black Friday
```
Tráfego normal: 100 req/s
Black Friday: 10.000 req/s

Solução:
- Aumentar worker_connections
- Aumentar rate limits
- Adicionar mais upstream servers
- Cache agressivo
```

### Cenário 2: Servidor Lento
```
Backend1: responde em 1s
Backend2: responde em 100ms
Backend3: responde em 100ms

Com round_robin: 33% das requisições ficam lentas
Com least_conn: Backend1 fica menos sobrecarregado
```

### Cenário 3: Ataque DDoS
```
10 milhões de requisições/s do mesmo IP

Proteção:
- Rate limiting por IP: 30 req/s
- Depois de exceder: responde 429 (Too Many Requests)
- Atacante não consegue derrubar o serviço
```

## Próximos Passos

1. **Adicionar cache HTTP** → Nginx cache_valid
2. **Adicionar compressão** → Gzip já está feito ✓
3. **Monitoramento** → Prometheus endpoint
4. **SSL** → Let's Encrypt em produção
5. **Database scaling** → Read replicas, sharding

## Referências

- https://nginx.org/en/docs/http/ngx_http_upstream_module.html
- https://nginx.org/en/docs/http/ngx_http_limit_req_module.html
- https://www.nginx.com/blog/nginx-load-balancing/

---

**Desenvolvido para TF04 - UniFAAT**
