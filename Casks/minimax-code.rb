cask "minimax-code" do
  version "3.1.31"
  url "https://github.com/tahelromero/minimax-spa/releases/download/minimax-code-v#{version}/minimax-code_#{version}_amd64.deb",
      verified: "github.com/tahelromero/minimax-spa/releases/download/minimax-code-v#{version}/checksums_minimax-code_#{version}_amd64.txt"

  name "MiniMax Code"
  desc "Agente de programación con IA de MiniMax (paquete Linux no oficial)"
  homepage "https://agent.minimax.io"

  depends_on arch: :x86_64
  depends_on linux: "/etc/os-release"

  installer script: {
    command: "sudo apt-get install --yes #{staged_path}/minimax-code_#{version}_amd64.deb",
  }

  uninstall script: {
    command: "sudo apt-get remove --yes minimax-code",
  }

  caveats <<~EOS
    MiniMax Code es software propietario de MiniMax. Este cask es un
    empaquetado no oficial construido a partir del binario oficial para macOS.

    Las actualizaciones se gestionan con apt o brew, no desde la propia app.
  EOS
end
