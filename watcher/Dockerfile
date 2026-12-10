FROM python:3.12-slim
WORKDIR /app
RUN pip install --no-cache-dir openpyxl watchdog
COPY xlsx_to_json.py watch_xlsx.py ./
ENV PYTHONUNBUFFERED=1 POLL=1
CMD ["python", "watch_xlsx.py", "/data/in", "/data/out"]