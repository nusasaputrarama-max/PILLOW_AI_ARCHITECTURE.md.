# PILLOW — AI Architecture

> Pillow is an AI agent that works like the big ones (GPT, Gemini, Muse,
> Claude): it takes tasks, does them, learns from its own work, and keeps
> getting better by itself. It is built to be published so other people can
> use it.
>
> Roles: **Muse** leads everything (architecture + implementation).
> **ChatGPT** only helps / reviews. **Rama** is the founder and decides.

## 1. Vision

- A task agent anyone can talk to: give it a job, it does the job.
- Self-developing: every run is reviewed, lessons are saved, the agent's
  own workflow improves over time — automatically, on a schedule.
- Publishable: usable by other people, not just its owner.

## 2. What Pillow is NOT

- Pillow does **not** train a foundation model from scratch. Training a
  GPT/Claude-class model needs data-centre-scale compute and is out of
  reach for an individual builder.
- Pillow **rents its brain**: it calls an existing large model through an
  API, and all of Pillow's own value lives in the orchestration, memory,
  tools, and the self-improvement loop around that model.

## 3. System overview

```
User ──► Interface (chat / task) ──► n8n (orchestration)
                                        │
                     ┌──────────────────┼──────────────────┐
                     ▼                  ▼                  ▼
              Task Agent          Memory &            Self-improvement
           (does the job)      learning log                loop
                     │                  │                  │
                     └─────────┬────────┴─────────┬────────┘
                               ▼                  ▼
                        LLM brain           Publish layer
                  Muse Spark 1.3      (Telegram bot /
                  via APInex (free)    web chat — later)
```

## 4. Components

### 4.1 Brain — LLM

- Model: `free/muse-spark-1.3` through the APInex gateway
  (`https://api.apinex.bond/v1`, OpenAI-compatible `/chat/completions`).
- Free tier: 20M tokens/day on free-category models (verified live
  2026-11-07/08; a test call with 516 tokens cost 0).
- The API key is **never** pasted in chat or committed to any repo. It
  lives in the Secure Vault / n8n credential store and is passed only as
  a Bearer header at call time.

### 4.2 Orchestration — n8n

- n8n 2.49.8, self-hosted on the builder VM (`localhost:5678`).
- Data dir `~/workspace/n8n-data` (workflows, credentials, encryption
  key — all under the workspace so they survive VM replacement).
- Workflows are the unit of behaviour: each capability is one workflow,
  versioned as JSON in this repo.

### 4.3 Task Agent (v1)

- Receives a task, plans the steps, uses tools, returns a result.
- Tools (growing list): shell commands, HTTP calls, file read/write,
  repo operations.
- Every task run is logged: what was asked, what was done, what worked.

### 4.4 Memory & learning log

- `loop-log.md` — timestamped record of every loop run: repo state,
  n8n health, self-review notes.
- Lessons are written in plain language so a human (or GPT, reviewing)
  can read them. Nothing is hidden in a black box.

### 4.5 Self-improvement loop (live)

- Workflow: **"Pillow — Self-Improvement Loop"** (n8n, active).
- Schedule: every 30 minutes.
- Stage 1 (live): heartbeat — checks repo HEAD and n8n health, appends
  the state to `loop-log.md`.
- Stage 2 (needs the API key): the loop sends the recent log to the LLM,
  which writes ONE concrete improvement for Pillow's own workflow, and
  that improvement is appended to the log. The next loop runs read it.
- The loop never spends money, never calls a paid model, and never
  touches production systems.

## 5. Security rules

1. No API key, token, password, or seed phrase in chat, in the repo, or
   in any log. Keys go through the Secure Vault only.
2. Free-tier models only, unless Rama explicitly approves a paid call.
3. No irreversible action (delete, publish, send, spend) without Rama's
   explicit OK for that action.
4. No training, fine-tuning, or model upload without a separate decision.
5. Every workflow change is committed to this repo before it is treated
   as real.

## 6. Repo layout

| File | What it is |
| --- | --- |
| `PILLOW_AI_ARCHITECTURE.md` | This document |
| `pillow-loop.json` | The self-improvement loop workflow (n8n export) |
| `loop.sh` | The script the loop runs every 30 minutes |
| `loop-log.md` | The loop's running record (append-only) |

## 7. Roadmap

- **v1 — Task agent + loop stage 1** (in progress): n8n running, loop
  active, architecture written. Waiting on the APInex key to switch on
  the LLM.
- **v2 — Self-review + memory**: loop stage 2 live (LLM self-review),
  task history becomes searchable memory, Pillow starts each task with
  relevant past lessons.
- **v3 — Publish**: Telegram bot (BotFather token, polling/webhook) or a
  web chat page, so other people can use Pillow. Needs a public URL for
  webhooks (tunnel or hosted n8n) — decision still open.
- **v4 — Growth**: more tools, more workflows, community feedback loop.

## 8. Status (2026-11-29, ~22:15 WIB)

- n8n 2.49.8 installed and running (`localhost:5678`, HTTP 200).
- Loop workflow imported and **active**, schedule every 30 min.
- Loop script test-run OK (22:12 WIB); first scheduled run ~22:30 WIB.
- Architecture: this document.
- Blocked on: APInex API key (Rama has the secure entry card).
