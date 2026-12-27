"""ASGI entry point for the standalone Vercel project."""

from src.vtrans.main import create_app

app = create_app()


@app.middleware("http")
async def finish_turn_writes(request, call_next):
    # Vercel can suspend the instance as soon as the response is sent.
    try:
        return await call_next(request)
    finally:
        if request.method == "POST" and request.url.path.endswith("/turns"):
            await request.app.state.services.pipeline.drain()
