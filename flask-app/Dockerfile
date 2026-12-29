FROM docker.io/library/python:3.12-slim
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
ARG UNEAT_RELEASE=development
ENV UNEAT_RELEASE=$UNEAT_RELEASE
WORKDIR /app
COPY app/requirements.txt ./
RUN python -m pip install --no-cache-dir --only-binary=:all: -r requirements.txt && python -m pip check
COPY app/*.py ./
COPY app/views/ ./views/
COPY app/static/ ./static/
USER 1000:1000
EXPOSE 5000
CMD ["python", "-m", "gunicorn", "--bind", "0.0.0.0:5000", "main:app"]
