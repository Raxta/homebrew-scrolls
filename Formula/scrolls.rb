class Scrolls < Formula
  desc "Local task tracker and knowledge base for developers and AI agents"
  homepage "https://github.com/Raxta/scrolls"
  url "https://github.com/Raxta/scrolls/archive/8a2d5f20b5a1abb975fbfcf2a50423a468ed8a53.tar.gz"
  version "0.1.0"
  sha256 "d230befc47fe6b220ca10fee6bc97231687954858f8a5996f460dfce981cb363"
  license "MIT"

  depends_on "go" => :build
  depends_on "node" => :build

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    depends_on arch: :x86_64
  end

  # Use the keg executable with a separate per-user profile, without a ZIP installation.
  patch :DATA

  def install
    ENV["CGO_ENABLED"] = "0"
    ENV["GOTOOLCHAIN"] = "local"
    cd "web" do
      system "npm", "ci", "--include=dev", "--no-audit", "--no-fund"
      system "npm", "run", "build"
    end
    commit = File.basename(stable.url, ".tar.gz")
    ldflags = "-X main.version=v#{version} -X main.revision=#{commit}"
    system "go", "build", *std_go_args(ldflags:), "-buildvcs=false", "-mod=readonly", "./cmd/scrolls"
    doc.install "THIRD_PARTY_NOTICES.txt"
  end

  def caveats
    <<~EOS
      Run scrolls start to create your Homebrew profile.
      Run scrolls stop before upgrading or removing the formula.
      Back up your profile separately. Homebrew does not manage Scrolls data.
    EOS
  end

  test do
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

__END__
--- a/cmd/scrolls/main.go
+++ b/cmd/scrolls/main.go
@@ -12,0 +13 @@
+	"scrolls/internal/managed"
@@ -50,0 +52 @@
+	managed.BrewTag, managed.BrewRevision = version, revision
@@ -55,8 +57,3 @@
-	case "install":
-		return runInstall(ctx, cmdArgs, lookupEnv, logger)
-	case "uninstall":
-		return runUninstall(ctx, cmdArgs, logger)
-	case "update":
-		return runUpdate(ctx, cmdArgs, logger, os.Stdout, updateSource)
-	case "rollback":
-		return runRollback(ctx, cmdArgs, logger, os.Stdout)
+	case "install", "uninstall", "update", "rollback":
+		fmt.Fprintln(os.Stderr, "Homebrew manages this installation. Stop Scrolls before brew upgrade scrolls or brew uninstall scrolls.")
+		return 1
@@ -115,4 +111,0 @@
-  install   Install a verified release for this user (see scrolls install --help)
-  uninstall Remove the stopped application and keep user data and settings
-  update    Update the managed installation or check releases with --check
-  rollback  Restore an earlier release and data, saving later writes separately
@@ -126,4 +119,4 @@
-Managed installation:
-  Read docs/first-run.md or docs/first-run.ru.md in the verified ZIP.
-  Use the extracted program for install and uninstall. Use the installed
-  path for start, status, stop, update and rollback. PATH stays unchanged.
+Homebrew installation:
+  Run scrolls start to initialize your private profile.
+  Stop Scrolls and back up the profile before brew upgrade scrolls.
+  Use brew uninstall scrolls to remove the program and retain the profile.
--- a/cmd/scrolls/cmd_start.go
+++ b/cmd/scrolls/cmd_start.go
@@ -48 +48 @@
-	current, lock, err := managed.LockInstallation(ctx)
+	current, lock, err := managed.LockInstallation(ctx, true)
@@ -85 +85 @@
-			fmt.Println("State: absent. Run scrolls install from an extracted release.")
+			fmt.Println("State: absent. Run scrolls start to initialize the Homebrew profile.")
--- a/cmd/scrolls/cmd_stop.go
+++ b/cmd/scrolls/cmd_stop.go
@@ -30 +30 @@
-	current, lock, err := managed.LockInstallation(ctx)
+	current, lock, err := managed.LockInstallation(ctx, false)
--- a/internal/managed/paths.go
+++ b/internal/managed/paths.go
@@ -25 +25 @@
-		base, sub = home, ".local/share/scrolls"
+		base, sub = home, ".local/share/scrolls-homebrew"
@@ -27 +27 @@
-			sub = "Library/Application Support/Scrolls"
+			sub = "Library/Application Support/Scrolls-Homebrew"
--- a/internal/managed/launch.go
+++ b/internal/managed/launch.go
@@ -33 +33 @@
-	return filepath.Join(c.Root, "versions", c.Installation.Tag, executableName())
+	return brewExecutable
@@ -38 +38 @@
-func LockInstallation(ctx context.Context) (Current, *datalock.Lock, error) {
+func LockInstallation(ctx context.Context, create bool) (Current, *datalock.Lock, error) {
@@ -40,0 +41,8 @@
+		return Current{}, nil, err
+	}
+	if create {
+		if err := os.MkdirAll(filepath.Dir(root), 0700); err != nil {
+			return Current{}, nil, err
+		}
+	}
+	if err := ensurePrivateDir(root, create); err != nil {
@@ -50 +58 @@
-	current, err := Load()
+	current, err := loadBrew(lock.Dir, create)
@@ -91,0 +100,3 @@
+		if instance.Tag != BrewTag {
+			return Instance{}, errors.New("stop the previous Homebrew version before starting this version")
+		}
--- a/internal/managed/settings.go
+++ b/internal/managed/settings.go
@@ -5,0 +6 @@
+	"os"
@@ -25 +26,37 @@
-	return loadInstallation(root, false)
+	return loadBrew(root, false)
+}
+
+var BrewTag, BrewRevision string
+var brewExecutable, brewExecutableErr = os.Executable()
+
+// Only start may create a profile, while holding the installation lock.
+// Homebrew owns the executable. A keg replacement keeps the profile ID.
+func loadBrew(root string, create bool) (Current, error) {
+	if brewExecutableErr != nil {
+		return Current{}, brewExecutableErr
+	}
+	for _, dir := range []string{root, filepath.Join(root, "config")} {
+		if err := ensurePrivateDir(dir, create); err != nil {
+			return Current{}, err
+		}
+	}
+	var p Profile
+	path := filepath.Join(root, "config", "profile.json")
+	err := readRecord(path, &p)
+	if create && errors.Is(err, os.ErrNotExist) {
+		plan, err := newPlan(root, Options{}, nil)
+		if err != nil {
+			return Current{}, err
+		}
+		p = plan.Profile
+		if err := writeRecord(path, p); err != nil {
+			return Current{}, err
+		}
+	} else if err != nil {
+		return Current{}, err
+	}
+	if !validProfile(p) || p.DataDir != filepath.Join(root, "data") || validSelection(root, p, Options{}) != nil {
+		return Current{}, errors.New("invalid Homebrew profile or changed data directory")
+	}
+	i := Installation{InstallID: p.ProfileID, Tag: BrewTag, Revision: BrewRevision}
+	return Current{Root: root, Installation: i, Profile: p}, nil
--- a/internal/managed/instance.go
+++ b/internal/managed/instance.go
@@ -94 +94 @@
-		i.InstallID != c.Installation.InstallID || i.Tag != c.Installation.Tag || i.DataDir != c.Profile.DataDir || i.DataIdentity != c.Profile.DataIdentity {
+		i.InstallID != c.Installation.InstallID || !tagPattern.MatchString(i.Tag) || i.DataDir != c.Profile.DataDir || i.DataIdentity != c.Profile.DataIdentity {
--- a/internal/managed/stop.go
+++ b/internal/managed/stop.go
@@ -17,4 +17,2 @@
-	for _, name := range []string{installedRecord, installingRecord, removingRecord} {
-		if _, err := os.Lstat(filepath.Join(root, name)); !errors.Is(err, os.ErrNotExist) {
-			return false
-		}
+	if _, err := os.Lstat(filepath.Join(root, "config", "profile.json")); !errors.Is(err, os.ErrNotExist) {
+		return false
