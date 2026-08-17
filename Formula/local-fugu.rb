class LocalFugu < Formula
  desc "Multi-model orchestrator for coding agents, with a MAGI console"
  homepage "https://github.com/Aosanori/local-fugu"
  url "https://github.com/Aosanori/local-fugu/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "03a1f29514f3c4b31a9e11a82fe27337dbde88aa75327a254942ff6787597d3a"
  license "MIT"
  head "https://github.com/Aosanori/local-fugu.git", branch: "main"

  depends_on "bun"
  depends_on :macos

  def install
    libexec.install Dir["*"]

    # The config is meant to be edited — pool members, scorers, routing — so it
    # lives in etc, where Homebrew leaves it alone across upgrades. Symlinking
    # it back keeps the code's own default path (../config.json) pointing at
    # the copy the user actually edits.
    (etc/"local-fugu").install libexec/"config.json" => "config.json"
    libexec.install_symlink etc/"local-fugu/config.json"

    (bin/"local-fugu").write <<~EOS
      #!/bin/bash
      export FUGU_CONFIG="${FUGU_CONFIG:-#{etc}/local-fugu/config.json}"
      exec "#{Formula["bun"].opt_bin}/bun" run "#{libexec}/src/server.ts" "$@"
    EOS

    (bin/"magi").write <<~EOS
      #!/bin/bash
      exec "#{Formula["bun"].opt_bin}/bun" run "#{libexec}/scripts/magi.ts" "$@"
    EOS
  end

  def caveats
    <<~EOS
      local-fugu fans a turn out to several local models, so it needs a model
      runtime already serving them:

        1. LM Studio (https://lmstudio.ai/) with the pool loaded, e.g.
             lms load qwen/qwen3.8-27b   --context-length 65536 --gpu max -y
             lms load google/gemma-4-31b --context-length 65536 --gpu max -y
             lms load meta/muse-glimmer  --context-length 65536 --gpu max -y
           Load with an explicit context and no TTL — an idle unload mid
           fan-out fails the turn.

        2. Edit the pool to match what you actually run:
             #{etc}/local-fugu/config.json

      Then:

        local-fugu          # OpenAI-compatible gateway on :4141
        magi                # MAGI console in the terminal

      Point a client at http://localhost:4141/v1, or open that URL in a
      browser for the same console. Verification scorers default to
      "dart analyze" and "dart test"; change them in config.json.
    EOS
  end

  test do
    # Both commands are long-running servers/consoles, so exercise the parts
    # that must be intact for them to start: a parseable config and a module
    # graph that loads.
    assert_path_exists etc/"local-fugu/config.json"
    system Formula["bun"].opt_bin/"bun", "-e",
           "const c = await import('#{libexec}/src/config.ts'); " \
           "if (!c.config.pool.length) throw new Error('empty pool')"
  end
end
