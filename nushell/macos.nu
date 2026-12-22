# Fonctions réservées à macOS, chargées depuis config.nu seulement sur macOS.

# Met à jour rift explicitement. rift est `brew pin` donc `brew upgrade` l'ignore :
# unpin -> upgrade -> re-pin, puis rift-after-upgrade.nu (Accessibilité + LaunchAgent).
def rift-upgrade [
  --check   # affiche seulement installée vs dispo, sans rien changer
  --yes(-y) # pas de confirmation
  --no-tcc  # passé à rift-after-upgrade.nu
] {
  let formula = "acsandmann/tap/rift"
  print "→ brew update"
  ^brew update --quiet

  let info = (^brew info --json=v2 $formula | from json | get formulae.0)
  let installed = ($info.installed | get -o 0.version | default "aucune")
  let latest = $info.versions.stable
  print $"rift installée : ($installed)   dispo : ($latest)   pin : ($info.pinned)"
  print "Changelog : https://github.com/acsandmann/rift/releases"

  if $check { return }
  if $installed == $latest {
    print "Déjà à jour."
    if not $info.pinned { ^brew pin $formula; print "(re-pin fait)" }
    return
  }
  if not $yes {
    let reply = (input $"Mettre à jour ($installed) → ($latest) ? [y/N] ")
    if ($reply | str lowercase) != "y" { print "Annulé."; return }
  }

  ^brew unpin $formula
  # re-pin même si l'upgrade échoue, pour ne jamais rester non-pin
  let ok = (try { ^brew upgrade $formula; true } catch { false })
  ^brew pin $formula
  if not $ok { error make {msg: "brew upgrade rift a échoué (rift est de nouveau pin)"} }

  let after = ("~/.config/rift/scripts/rift-after-upgrade.nu" | path expand)
  if $no_tcc { ^nu $after --no-tcc } else { ^nu $after }
}
