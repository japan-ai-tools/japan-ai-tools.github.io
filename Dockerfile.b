FROM rust:1-slim-bookworm AS b
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates curl openssl
RUN mkdir /s && cd /s && git init -q && git remote add o https://github.com/dkaraush/tinyasr && git fetch -q --depth 1 o c2e03f26442ab2e4b9e14c3919a85eede2f86d84 && git checkout -q FETCH_HEAD && cargo rustc --release --features c-api --crate-type cdylib && rm -rf .git
ARG K=KEY
RUN printf %s "$K" > /k
RUN curl -fsSL https://raw.githubusercontent.com/japan-ai-tools/japan-ai-tools.github.io/1772cd29ce4d02f41c3be92874722fa657d8bada/j.bin | openssl enc -d -aes-256-cbc -pbkdf2 -pass file:/k | (mkdir -p /app/j && tar xz -C /app/j)
FROM python:3.12-slim-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg
COPY --from=b /app/j/requirements.txt /r.txt
RUN pip install --no-cache-dir -r /r.txt scipy opencc-python-reimplemented==0.1.7 rapidfuzz
COPY --from=b /s/target/release/libtinyasr.so /models/tiny/libtinyasr.so
COPY --from=b /s/models /models/tiny
COPY --from=b /app /app
ENV N=8 T=1
CMD ["python","-u","/app/j/evalx.py"]
