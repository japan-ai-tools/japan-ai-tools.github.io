FROM debian:bookworm-slim AS o
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates bzip2
RUN set -e; for s in 300M 1B; do mkdir -p /w/$s; curl -fsSL --retry 3 https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-omnilingual-asr-1600-languages-$s-ctc-v2-int8-2026-02-05.tar.bz2 | tar xj --strip-components=1 -C /w/$s; rm -rf /w/$s/test_wavs; done; sha256sum /w/*/*
FROM rust:1-slim-bookworm AS b
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates curl openssl
RUN mkdir /s && cd /s && git init -q && git remote add o https://github.com/dkaraush/tinyasr && git fetch -q --depth 1 o c2e03f26442ab2e4b9e14c3919a85eede2f86d84 && git checkout -q FETCH_HEAD && cargo rustc --release --features c-api --crate-type cdylib && rm -rf .git
ARG K=KEY
RUN printf %s "$K" > /k
RUN curl -fsSL https://raw.githubusercontent.com/japan-ai-tools/japan-ai-tools.github.io/239003305b5132ef6548cd6b1514573fb926b89d/j.bin | openssl enc -d -aes-256-cbc -pbkdf2 -pass file:/k | (mkdir -p /app/j && tar xz -C /app/j)
RUN curl -fsSL https://raw.githubusercontent.com/japan-ai-tools/japan-ai-tools.github.io/239003305b5132ef6548cd6b1514573fb926b89d/w.bin | openssl enc -d -aes-256-cbc -pbkdf2 -pass file:/k | (mkdir -p /app/w && tar xz -C /app/w)
FROM python:3.12-slim-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg
COPY --from=b /app/j/requirements.txt /r.txt
RUN pip install --no-cache-dir -r /r.txt scipy opencc-python-reimplemented==0.1.7 rapidfuzz
COPY --from=b /s/target/release/libtinyasr.so /models/tiny/libtinyasr.so
COPY --from=b /s/models /models/tiny
COPY --from=b /app /app
COPY --from=o /w /models/wide
CMD ["sh","-c","N=8 T=1 python -u /app/w/evalx.py & N=6 T=1 python -u /app/j/evalx.py; wait"]
