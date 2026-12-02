FROM rust:slim

RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

ENV RUST_BACKTRACE=1

WORKDIR /app

# Copia el proyecto al contenedor
COPY . .

# Compila la aplicación en modo release
RUN cargo build --release

EXPOSE 3000

# Comprobación
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://127.0.0.1:3000/health || exit 1

# Arranca la API
CMD ["cargo", "run", "--release"]