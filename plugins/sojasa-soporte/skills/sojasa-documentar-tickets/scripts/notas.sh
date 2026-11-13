#!/bin/zsh
# Notas de macOS (iCloud/Notes): leer y marcar tickets
nota_texto() { osascript -e "tell application \"Notes\"
  repeat with nt in notes of folder \"Notes\" of account \"iCloud\"
    if name of nt starts with \"$1\" then return plaintext of nt
  end repeat
end tell" 2>/dev/null; }
nota_titulo() { osascript -e "tell application \"Notes\"
  repeat with nt in notes of folder \"Notes\" of account \"iCloud\"
    if name of nt starts with \"$1\" then return name of nt
  end repeat
end tell" 2>/dev/null; }
nota_marcar() { # agrega ✅ al título (primera línea del cuerpo) si no lo tiene
  osascript -e "tell application \"Notes\"
  repeat with nt in notes of folder \"Notes\" of account \"iCloud\"
    if name of nt starts with \"$1\" then
      set t to name of nt
      if t does not contain \"✅\" then
        set b to body of nt
        set AppleScript's text item delimiters to t
        set partes to text items of b
        set AppleScript's text item delimiters to (t & \" ✅\")
        set body of nt to (partes as string)
        set AppleScript's text item delimiters to \"\"
      end if
      return name of nt
    end if
  end repeat
end tell" 2>/dev/null; }
