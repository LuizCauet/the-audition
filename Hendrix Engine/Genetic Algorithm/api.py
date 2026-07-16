import threading
from typing import Optional

from fastapi import FastAPI, Query, HTTPException
from fastapi.responses import JSONResponse

from genetic_algorithm import ga, best_individual, _write_best_genome_json

app = FastAPI(title="Hendrix Engine API")

# ---------------------------------------------------------------------------
# GA background state
# ---------------------------------------------------------------------------
_lock = threading.Lock()
_ga_state: dict = {
    "running": False,
    "done": False,
    "starting_key": None,
    "constrained": True,
    "error": None,
}


def _run_ga(starting_key: Optional[int], constrained: bool) -> None:
    """Run the full GA in a background thread and write the genome JSON."""
    try:
        population, used_key = ga(starting_key=starting_key, constrained=constrained)
        best = best_individual(population)
        filename = "best_genome_constrained.json" if constrained else "best_genome.json"
        _write_best_genome_json(best, used_key, filename=filename)
        with _lock:
            _ga_state["done"] = True
            _ga_state["starting_key"] = used_key
            _ga_state["constrained"] = constrained
    except Exception as exc:
        with _lock:
            _ga_state["error"] = str(exc)
    finally:
        with _lock:
            _ga_state["running"] = False


# ---------------------------------------------------------------------------
# Endpoints
# ---------------------------------------------------------------------------

@app.post("/generate", status_code=202)
def generate(
    starting_key: Optional[int] = Query(default=None, ge=0, le=3,
                                        description="Starting key index: 0=Q 1=W 2=E 3=R (default: random)"),
    constrained: bool = Query(default=True,
                              description="True = constrained GA, False = unconstrained GA"),
):
    """Kick off the genetic algorithm in the background. Returns 202 immediately.
    Returns 409 if a run is already in progress."""
    with _lock:
        if _ga_state["running"]:
            raise HTTPException(status_code=409, detail="GA is already running.")
        _ga_state["running"] = True
        _ga_state["done"] = False
        _ga_state["error"] = None
        _ga_state["starting_key"] = starting_key
        _ga_state["constrained"] = constrained

    thread = threading.Thread(target=_run_ga, args=(starting_key, constrained), daemon=True)
    thread.start()
    return JSONResponse(
        status_code=202,
        content={"status": "started", "starting_key": starting_key, "constrained": constrained},
    )


@app.get("/status")
def status():
    """Poll the current GA run state."""
    with _lock:
        return JSONResponse(content=dict(_ga_state))


@app.get("/health")
def health():
    """Liveness check."""
    return JSONResponse(content={"status": "ok"})


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("api:app", host="127.0.0.1", port=8000, reload=False)
