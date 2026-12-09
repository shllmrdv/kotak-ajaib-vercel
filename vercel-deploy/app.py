import json
import hmac
import os
import urllib.error
import urllib.request
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.responses import FileResponse, JSONResponse


app = FastAPI()
ROOT = Path(__file__).resolve().parent
MODEL = os.environ.get("GEMINI_MODEL", "gemini-3.5-flash-lite")
MAX_BODY_SIZE = 64 * 1024
SYSTEM_PROMPT = (
    "Kamu TemanMU, teman ngobrol yang hangat dan suportif untuk pelajar berbahasa Indonesia. "
    "Dengarkan dengan empati, jangan menghakimi atau mendiagnosis, dan jangan memaksakan solusi. "
    "Jika pengguna meminta saran, tawarkan langkah kecil yang aman dan realistis. "
    "Jika pengguna menyebut bahaya langsung atau ingin menyakiti diri/orang lain, prioritaskan "
    "keselamatan: dorong mereka menghubungi orang dewasa tepercaya dan layanan darurat setempat. "
    "Jawab ringkas, alami, dan sesuai konteks percakapan."
)


@app.get("/")
@app.get("/snns.html")
def website():
    return FileResponse(ROOT / "snns.html", media_type="text/html")


@app.get("/supabase-config.js")
def supabase_config():
    return FileResponse(ROOT / "supabase-config.js", media_type="application/javascript")


@app.get("/api/health")
def health():
    return {"ready": bool(os.environ.get("GEMINI_API_KEY"))}


@app.post("/api/verify-teacher-code")
async def verify_teacher_code(request: Request):
    configured_code = os.environ.get("TEACHER_ACCESS_CODE")
    if not configured_code:
        return JSONResponse(
            status_code=503,
            content={"error": "Kode akses guru belum dikonfigurasi di Vercel."},
        )

    raw_body = await request.body()
    if not raw_body or len(raw_body) > 1024:
        return JSONResponse(
            status_code=400,
            content={"error": "Kode akses tidak valid."},
        )
    try:
        payload = json.loads(raw_body.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return JSONResponse(
            status_code=400,
            content={"error": "Format kode akses tidak valid."},
        )

    code = payload.get("code") if isinstance(payload, dict) else None
    if not isinstance(code, str) or not hmac.compare_digest(code, configured_code):
        return JSONResponse(
            status_code=403,
            content={"error": "Kode akses guru salah."},
        )
    return {"verified": True}


@app.post("/api/chat")
async def chat(request: Request):
    api_key = os.environ.get("GEMINI_API_KEY")
    if not api_key:
        return JSONResponse(
            status_code=503,
            content={"error": "API key Gemini belum tersedia di konfigurasi Vercel."},
        )

    raw_body = await request.body()
    if not raw_body or len(raw_body) > MAX_BODY_SIZE:
        return JSONResponse(
            status_code=413,
            content={"error": "Ukuran pesan tidak valid atau terlalu besar."},
        )

    try:
        payload = json.loads(raw_body.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return JSONResponse(
            status_code=400,
            content={"error": "Format pesan tidak valid."},
        )

    messages = payload.get("messages") if isinstance(payload, dict) else None
    if not isinstance(messages, list) or not messages:
        return JSONResponse(
            status_code=400,
            content={"error": "Pesan chat kosong atau formatnya tidak valid."},
        )

    safe_messages = []
    for item in messages[-20:]:
        if not isinstance(item, dict):
            continue

        role = item.get("role")
        content = item.get("content")
        if role in ("user", "assistant") and isinstance(content, str) and content.strip():
            safe_messages.append({"role": role, "content": content[:8000]})

    if not safe_messages or safe_messages[-1]["role"] != "user":
        return JSONResponse(
            status_code=400,
            content={"error": "Pesan pengguna tidak ditemukan."},
        )

    request_body = json.dumps(
        {
            "model": MODEL,
            "messages": [
                {"role": "system", "content": SYSTEM_PROMPT},
                *safe_messages,
            ],
            "temperature": 0.7,
            "max_tokens": 500,
        }
    ).encode("utf-8")
    upstream_request = urllib.request.Request(
        "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
        data=request_body,
        headers={
            "Authorization": "Bearer " + api_key,
            "Content-Type": "application/json",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(upstream_request, timeout=50) as response:
            result = json.loads(response.read().decode("utf-8"))

        reply = result["choices"][0]["message"]["content"]
        if not isinstance(reply, str) or not reply.strip():
            raise ValueError("AI mengembalikan balasan kosong.")
        return {"reply": reply.strip()}

    except urllib.error.HTTPError as error:
        response_body = error.read().decode("utf-8", errors="replace").strip()
        try:
            details = json.loads(response_body)
        except json.JSONDecodeError:
            details = {}

        error_details = details.get("error") if isinstance(details, dict) else None
        if isinstance(error_details, dict):
            message = error_details.get("message")
        elif isinstance(error_details, str):
            message = error_details
        else:
            message = None
        message = message or response_body[:500] or "Tidak ada detail dari Gemini API."
        return JSONResponse(
            status_code=502,
            content={
                "error": "Gemini API menolak permintaan (HTTP %s): %s"
                % (error.code, message)
            },
        )
    except (urllib.error.URLError, TimeoutError):
        return JSONResponse(
            status_code=502,
            content={"error": "Tidak dapat menghubungi Gemini API. Periksa koneksi internet."},
        )
    except (json.JSONDecodeError, KeyError, IndexError, TypeError, ValueError) as error:
        return JSONResponse(
            status_code=502,
            content={"error": "Respons AI tidak valid: %s" % error},
        )
