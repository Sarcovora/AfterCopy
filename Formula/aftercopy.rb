class Aftercopy < Formula
  desc "Verify photo and folder transfers on macOS"
  homepage "https://github.com/Sarcovora/AfterCopy"
  license "MIT"
  head "https://github.com/Sarcovora/AfterCopy.git", branch: "main"

  depends_on macos: :sonoma

  def install
    system "Scripts/package.sh"
    libexec.install ".build/AfterCopy.app"
    (bin/"aftercopy").write <<~SH
      #!/bin/sh
      exec /usr/bin/open "#{opt_libexec}/AfterCopy.app"
    SH
    chmod 0755, bin/"aftercopy"
  end

  test do
    assert_predicate bin/"aftercopy", :executable?
    app = libexec/"AfterCopy.app"
    assert_path_exists app/"Contents/MacOS/AfterCopy"
    assert_path_exists app/"Contents/Resources/AfterCopy.icns"
    system "/usr/bin/codesign", "--verify", "--strict", app
  end
end
