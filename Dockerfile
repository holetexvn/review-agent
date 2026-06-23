FROM node:20-slim

# git, jq, curl + GitHub CLI (gh)
RUN apt-get update && apt-get install -y curl jq git wget && \
    mkdir -p -m 755 /etc/apt/keyrings && \
    wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg > /etc/apt/keyrings/githubcli-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list && \
    apt-get update && apt-get install -y gh && rm -rf /var/lib/apt/lists/*

# Claude Code CLI (cung cấp lệnh `claude` / `claude -p`)
RUN npm install -g @anthropic-ai/claude-code

WORKDIR /app
COPY review.sh .
RUN chmod +x review.sh
ENTRYPOINT ["./review.sh"]
