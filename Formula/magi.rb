class Magi < Formula
  desc "Multi-model orchestrator for coding agents, with a MAGI console"
  homepage "https://github.com/Aosanori/magi"
  url "https://github.com/Aosanori/magi/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "e29e1b94df529d1d43d1d8df0196ba3a9cf435f636406fed52916dac47d9539f"
  license "MIT"
  head "https://github.com/Aosanori/magi.git", branch: "main"

  depends_on "bun"
  depends_on :macos

  def install
    libexec.install Dir["*"]

    # The config is meant to be edited — pool members, scorers, routing — so it
    # lives in etc, where Homebrew leaves it alone across upgrades. Symlinking
    # it back keeps the code's own default path (../config.json) pointing at
    # the copy the user actually edits.
    (etc/"magi").install libexec/"config.json" => "config.json"
    libexec.install_symlink etc/"magi/config.json"

    (bin/"magi").write <<~EOS
      #!/bin/bash
      export MAGI_CONFIG="${MAGI_CONFIG:-#{etc}/magi/config.json}"
      exec "#{Formula["bun"].opt_bin}/bun" run "#{libexec}/src/cli.ts" "$@"
    EOS
  end

  def caveats
    <<~EOS
      magi fans a turn out to several local models, so it needs a model runtime
      already serving them:

        1. LM Studio (https://lmstudio.ai/) with the pool loaded, e.g.
             lms load qwen/qwen3.8-27b   --context-length 65536 --gpu max -y
             lms load google/gemma-4-31b --context-length 65536 --gpu max -y
             lms load meta/muse-glimmer  --context-length 65536 --gpu max -y
           Load with an explicit context and no TTL — an idle unload mid
           fan-out fails the turn.

        2. Edit the pool to match what you actually run, or pick it from the
           console's POOL button:
             #{etc}/magi/config.json

      Then:

        magi serve          # OpenAI-compatible gateway on :4141
        magi                # MAGI console in the terminal

      Point a client at http://localhost:4141/v1, or open that URL in a
      browser for the same console. Verification scorers default to
      "dart analyze" and "dart test"; change them in config.json.
    EOS
  end

  test do
    # magi and `magi serve` are both long-running, so exercise the parts that
    # must be intact for them to start: a parseable config and a module graph
    # that loads.
    assert_path_exists etc/"magi/config.json"
    system Formula["bun"].opt_bin/"bun", "-e",
           "const c = await import('#{libexec}/src/config.ts'); " \
           "if (!c.config.pool.length) throw new Error('empty pool')"
  end
end
