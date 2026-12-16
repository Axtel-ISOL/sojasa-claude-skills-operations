#!/bin/zsh
# Notas de macOS: leer, listar y marcar las notas de los tickets (una nota por ticket, título "IM… | SD…").
# Cuenta y carpeta salen de la configuración del usuario (NOTAS_CUENTA, NOTAS_CARPETA; por defecto iCloud › Notes).
# Cuidado: en la misma carpeta puede haber notas con credenciales; estas funciones solo tocan las que empiezan con el ID.
_nota_dónde() { echo "notes of folder \"${NOTAS_CARPETA:-Notes}\" of account \"${NOTAS_CUENTA:-iCloud}\""; }
nota_texto() { osascript -e "tell application \"Notes\"
  repeat with nt in $(_nota_dónde)
    if name of nt starts with \"$1\" then return plaintext of nt
  end repeat
end tell" 2>/dev/null; }
nota_titulo() { osascript -e "tell application \"Notes\"
  repeat with nt in $(_nota_dónde)
    if name of nt starts with \"$1\" then return name of nt
  end repeat
end tell" 2>/dev/null; }
nota_pendientes() { # títulos de las notas de tickets (IM/RF/PM) que todavía no tienen ✅, uno por línea
  osascript -e "tell application \"Notes\"
  set salida to \"\"
  repeat with nt in $(_nota_dónde)
    set t to name of nt
    if (t starts with \"IM\" or t starts with \"RF\" or t starts with \"PM\") and t does not contain \"✅\" then set salida to salida & t & linefeed
  end repeat
  return salida
end tell" 2>/dev/null; }
nota_marcar() { # agrega ✅ al título (primera línea del cuerpo) si no lo tiene
  osascript -e "tell application \"Notes\"
  repeat with nt in $(_nota_dónde)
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
