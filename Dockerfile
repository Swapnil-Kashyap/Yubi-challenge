FROM python:3.13.1-slim-bookworm
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
ENV PYTHONPATH=/app/src PYTHONDONTWRITEBYTECODE=1
RUN python -m pytest -q
CMD ["python", "-m", "bondpricer", "run", "--input", "data/sample_bonds.csv", "--output", "out/results.csv"]
