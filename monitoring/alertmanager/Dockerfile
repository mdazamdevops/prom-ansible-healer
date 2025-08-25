FROM python:3.9-slim

WORKDIR /app

RUN apt-get update && apt-get install -y \
    ansible \
    docker.io \
    curl \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY webhook-receiver.py .

EXPOSE 8080
CMD ["python", "webhook-receiver.py"]
