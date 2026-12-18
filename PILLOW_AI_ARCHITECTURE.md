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
                  Gemini 3.8 Flash     (Telegram bot /
                  free tier (Google)   web chat — later)
```

## 4. Components

### 4.1 Brain — LLM

- Model: `gemini-3.8-flash` on the Google AI Studio **free tier**
  (no card, no billing), called through the `custom.gemini` connector
  helper (`~/workspace/custom-connectors/custom.gemini/bin/gemini.py`,
  commands: `chat`, `list-models`, `tts`).
- Connected and verified live 2026-12-19 (chat, model list, and TTS
  all returned successfully). Latency can reach ~98s, so callers use
  a generous timeout (>=180s).
- The API key is **never** pasted in chat or committed to any repo. It
  lives in the Secure Vault and is swapped in only at call time; it
  never appears in env, files, or logs.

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
- Stage 2 (live since 2026-12-19): the loop sends the recent log to Gemini,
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

- **v1 — Task agent + loop stage 1** (done): n8n running, loop active,
  architecture written, Gemini brain connected 2026-12-19.
- **v2 — Self-review + memory** (in progress): loop stage 2 live
  (Gemini self-review since 2026-12-19),
  task history becomes searchable memory, Pillow starts each task with
  relevant past lessons.
- **v3 — Publish**: Telegram bot (BotFather token, polling/webhook) or a
  web chat page, so other people can use Pillow. Needs a public URL for
  webhooks (tunnel or hosted n8n) — decision still open.
- **v4 — Growth**: more tools, more workflows, community feedback loop.

## 8. Status (2026-12-19)

- Brain: Gemini free tier connected via `custom.gemini`; key in the
  Secure Vault. APInex/Puter routes are closed (both demanded payment).
- Loop stage 2 live: `loop.sh` calls Gemini (`gemini-3.8-flash`,
  timeout 240s) for self-review; on failure it logs and continues.
- n8n 2.49.8 self-hosted; a 15-minute watchdog restores/restarts it
  after VM replacements (restart loop, not yet stable).
- Next: finish n8n owner setup, build/test Pillow v1 end to end.
