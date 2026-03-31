from fastapi import FastAPI, Query
from fastapi.responses import JSONResponse

from genetic_algorithm import ga, top_individuals, format_sequence

app = FastAPI(title="Hendrix Engine API")

@app.post("/generate")
def generate(count: int = Query(default=10, ge=1, le=100, description="Number of top sequences to return")):
    """Run the genetic algorithm and return the top sequences."""
    population = ga()
    best = top_individuals(population, limit=count)
    sequences = [format_sequence(individual.genome) for individual in best]
    return JSONResponse(content={"sequences": sequences, "count": len(sequences)})

@app.route("/health")
def health():
    return "ok", 200

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("api:app", host="0.0.0.0", port=8000, reload=False)
