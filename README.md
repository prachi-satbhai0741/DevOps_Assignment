# iii DevOps Assignment

## Architecture

```
                        ┌─────────────────────────────────────────────────┐
                        │  GCP VPC  (us-central1)                         │
                        │                                                  │
   Internet             │  ┌──────────────────────────────────────────┐   │
   User / curl  ──443──►│  │  Private Subnet  10.0.1.0/24             │   │
                        │  │                                           │   │
                        │  │  ┌─────────────────────┐                 │   │
                        │  │  │  API Gateway VM      │                 │   │
                        │  │  │  Nginx  10.0.1.10    │                 │   │
                        │  │  │  (only public IP)    │                 │   │
                        │  │  └────────┬────────────-┘                 │   │
                        │  │           │ HTTP :3111                    │   │
                        │  │  ┌────────▼────────────┐                  │   │
                        │  │  │  iii Engine VM       │                  │   │
                        │  │  │  WebSocket  :49134   │                  │   │
                        │  │  │  REST API   :3111    │                  │   │
                        │  │  │  10.0.1.20           │                  │   │
                        │  │  └──────┬──────┬───────-┘                  │   │
                        │  │    WS ◄─┘      └─► WS                     │   │
                        │  │  ┌──────┴──┐  ┌────┴──────────┐           │   │
                        │  │  │Math VM  │  │ Caller VM      │           │   │
                        │  │  │Python   │  │ TypeScript     │           │   │
                        │  │  │math::add│  │math::add_two.. │           │   │
                        │  │  │10.0.1.30│  │10.0.1.40       │           │   │
                        │  │  └─────────┘  └────────────────┘           │   │
                        │  │                                              │   │
                        │  │  Firewall: port 443 open to internet only   │   │
                        │  └──────────────────────────────────────────────┘   │
                        └─────────────────────────────────────────────────────┘
```

### RPC Flow (what happens when you call the API)

```
curl POST /math/add-two-numbers
        │
        ▼
  API Gateway (Nginx)
        │  proxies to :3111
        ▼
  iii Engine  ──routes HTTP trigger──►  Caller Worker (TypeScript)
                                               │
                                               │  worker.trigger("math::add")
                                               │  (goes back through engine)
                                               ▼
                                        iii Engine  ──routes──►  Math Worker (Python)
                                                                        │
                                                                        │  a + b
                                                                        ▼
                                                                   returns { c: 300 }
                                                                        │
                                               ◄────────────────────────┘
                                               │
                                    returns { c: 300, running_total: 335 }
        ◄──────────────────────────────────────┘
```

---

## VMs Summary

| VM | Internal IP | Role | Machine Type |
|----|------------|------|-------------|
| api-gateway | 10.0.1.10 | Nginx reverse proxy, only public-facing VM | e2-micro |
| iii-engine  | 10.0.1.20 | iii engine + state worker | e2-micro |
| math-worker | 10.0.1.30 | Python worker: `math::add` | e2-micro |
| caller-worker | 10.0.1.40 | TypeScript worker: `math::add_two_numbers` | e2-micro |

All VMs use **e2-micro** (GCP free tier eligible).

---

## API Reference

### Endpoint

```
POST http://<GATEWAY_PUBLIC_IP>/math/add-two-numbers
Content-Type: application/json
```

### Request body

```json
{
  "a": 100,
  "b": 200
}
```

### Response

```json
{
  "c": 300,
  "running_total": 335
}
```

- `c` — sum of a and b
- `running_total` — cumulative total of all sums since the state worker started

### Example curl command

```bash
curl -X POST http://<GATEWAY_PUBLIC_IP>/math/add-two-numbers \
  -H 'Content-Type: application/json' \
  -d '{"a": 100, "b": 200}'
```

---

## Repository Structure

```
iii-devops-assignment/
├── README.md                        ← you are here
├── terraform/
│   ├── main.tf                      ← top-level: calls all modules
│   ├── variables.tf                 ← all input variables in one place
│   ├── outputs.tf                   ← prints gateway IP after deploy
│   └── modules/
│       ├── vpc/                     ← creates the VPC + private subnet
│       ├── vm/                      ← creates a single VM (used 4 times)
│       └── firewall/                ← firewall rules
├── scripts/
│   ├── install_iii.sh               ← installs the iii CLI on any VM
│   ├── start_engine.sh              ← starts the iii engine on engine VM
│   ├── start_math_worker.sh         ← starts Python worker
│   ├── start_caller_worker.sh       ← starts TypeScript worker
│   └── setup_gateway.sh             ← installs + configures Nginx
├── systemd/
│   ├── iii-engine.service           ← keeps engine running on reboot
│   ├── iii-math-worker.service      ← keeps Python worker running
│   └── iii-caller-worker.service    ← keeps TypeScript worker running
├── workers/
│   ├── math-worker/
│   │   └── math_worker.py           ← Python: adds two numbers + state
│   └── caller-worker/
│       └── src/worker.ts            ← TypeScript: HTTP trigger + RPC call
└── writeup.md                       ← production hardening notes
```

---

## How to Redeploy from Scratch

### Prerequisites
- GCP account with $300 free credits
- `gcloud` CLI installed and authenticated
- `terraform` installed (v1.5+)
- `node` and `python3` available locally (just for the iii CLI install)

### Step 1 — Install iii CLI locally
```bash
# macOS / Linux
curl -fsSL https://iii.dev/install.sh | sh
```

### Step 2 — Clone this repo
```bash
git clone <your-repo-url>
cd iii-devops-assignment
```

### Step 3 — Set your GCP project
```bash
gcloud auth login
gcloud config set project YOUR_PROJECT_ID
```

### Step 4 — Deploy infrastructure with Terraform
```bash
cd terraform
terraform init        # downloads GCP provider
terraform plan        # shows what will be created (review this!)
terraform apply       # actually creates VMs, VPC, firewall rules
```
After apply finishes, Terraform prints the **gateway public IP**.

### Step 5 — Deploy workers (SSH into each VM)
```bash
# The startup scripts run automatically on first boot via VM metadata.
# If you need to re-run manually:
gcloud compute ssh iii-engine   -- 'bash /opt/scripts/start_engine.sh'
gcloud compute ssh math-worker  -- 'bash /opt/scripts/start_math_worker.sh'
gcloud compute ssh caller-worker -- 'bash /opt/scripts/start_caller_worker.sh'
```

### Step 6 — Test the API
```bash
curl -X POST http://<GATEWAY_IP>/math/add-two-numbers \
  -H 'Content-Type: application/json' \
  -d '{"a": 10, "b": 20}'

# Expected: {"c":30,"running_total":30}
```

### Tear down
```bash
cd terraform
terraform destroy    # removes ALL resources, stops billing
```

---

## Production Hardening (what I would do before going live)

See [writeup.md](./writeup.md) for the full writeup.

**Short version:**
- TLS termination at the gateway with Let's Encrypt (Certbot)
- VPN or IAP (Identity-Aware Proxy) for SSH access instead of bastion
- Secrets in GCP Secret Manager instead of env vars
- Health checks + auto-restart on all systemd units
- Rate limiting on the Nginx gateway
- Private Google Access so VMs can pull packages without a public IP
