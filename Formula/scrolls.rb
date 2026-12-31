class Scrolls < Formula
  desc "Local task tracker and knowledge base for developers and AI agents"
  homepage "https://github.com/Raxta/scrolls"
  url "https://github.com/Raxta/scrolls/archive/3d01f06bf5bee087c5b5d67233911447d9e4441e.tar.gz"
  version "0.1.1"
  sha256 "9ee1d250f0d36809473490211e5711d5a7f0ef317652b358f95d1b3f7f5376f4"
  license "MIT"

  depends_on "go" => :build
  depends_on "node" => :build

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    depends_on arch: :x86_64
  end

  def install
    ENV["CGO_ENABLED"] = "0"
    ENV["GOTOOLCHAIN"] = "local"
    cd "web" do
      system "npm", "ci", "--include=dev", "--no-audit", "--no-fund"
      system "npm", "run", "build"
    end
    commit = File.basename(stable.url, ".tar.gz")
    ldflags = "-X main.version=v#{version} -X main.revision=#{commit}"
    args = std_go_args(ldflags:, output: libexec/"scrolls")
    system "go", "build", *args, "-buildvcs=false", "-mod=readonly", "./cmd/scrolls"
    (libexec/"scrolls.package").write "homebrew\n"
    bin.install_symlink libexec/"scrolls"
    doc.install "THIRD_PARTY_NOTICES.txt"
  end

  def caveats
    <<~EOS
      Run scrolls start to create your Homebrew profile.
      Run scrolls stop for each user before upgrading or removing the formula.
      Back up your profile separately. Homebrew does not manage Scrolls data.
    EOS
  end

  test do
    assert_equal "homebrew\n", (libexec/"scrolls.package").read
    assert_match "scrolls v#{version} (revision #{File.basename(stable.url, ".tar.gz")})",
                 shell_output("#{bin}/scrolls --version")
    assert_match "brew upgrade scrolls", shell_output("#{bin}/scrolls update --check 2>&1", 1)
    ENV["SCROLLS_HARNESS_TOKEN"] = SecureRandom.hex(32)
    ENV["SCROLLS_AGENT_TOKEN"] = SecureRandom.hex(32)
    begin
      system bin/"scrolls", "start", "--listen", "127.0.0.1:0"
      assert_match "State: running", shell_output("#{bin}/scrolls status")
    ensure
      system bin/"scrolls", "stop"
    end
    assert_match "State: stopped", shell_output("#{bin}/scrolls status", 3)
  end
end
