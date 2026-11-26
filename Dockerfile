# ---------- build ----------
FROM python:3.13-alpine AS build
WORKDIR /app
RUN apk add --no-cache build-base libxml2-dev libxslt-dev
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ---------- runtime ----------
FROM python:3.13-alpine AS runtime
RUN apk upgrade --no-cache \
 && apk add --no-cache libxml2 libxslt \
 && addgroup -S appgroup && adduser -S -G appgroup -H -s /sbin/nologin appuser
COPY --from=build /install /usr/local
RUN (pip uninstall -y setuptools || true) \
 && rm -rf /usr/local/lib/python3.13/site-packages/pip* \
           /usr/local/lib/python3.13/ensurepip \
           /usr/local/bin/pip*
WORKDIR /app
COPY --chown=appuser:appgroup main.py .

# ---------- final : image aplatie ----------
FROM scratch
COPY --from=runtime / /
ENV PATH=/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin \
    LANG=C.UTF-8 \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
USER appuser
EXPOSE 4000
HEALTHCHECK --interval=30s --timeout=3s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:4000')" || exit 1
CMD ["python", "main.py"]
