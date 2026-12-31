cask "minimax-code" do
  # Version de la app y "build id" completo (version upstream + revision de
  # empaquetado local). El release de GitHub usa el build id completo, asi que
  # las URLs deben llevar "3.1.31-1+local1" y no solo "3.1.31".
  # Al publicar una version nueva de MiniMax hay que actualizar ambas lineas.
  version "3.1.31"
  pkg_version = "3.1.31-1+local1"

  url "https://github.com/tahelromero/minimax-spa/releases/download/minimax-code-v#{pkg_version}/minimax-code_#{pkg_version}_amd64.deb",
      verified: "https://github.com/tahelromero/minimax-spa/releases/download/minimax-code-v#{pkg_version}/checksums_minimax-code_#{pkg_version}_amd64.txt"

  name "MiniMax Code"
  desc "Agente de programacion con IA de MiniMax (paquete Linux no oficial)"
  homepage "https://agent.minimax.io"

  depends_on arch: :x86_64
  depends_on linux: "/etc/os-release"

  installer script: {
    command: "sudo apt-get install --yes #{staged_path}/minimax-code_#{pkg_version}_amd64.deb",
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
