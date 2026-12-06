#!/bin/bash
# Copyright (C) 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
#
# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
# audit-personal-data.sh - escaneo de solo lectura de datos personales y de laboratorio antes de publicar.
#
# Uso:
#   tools/audit-personal-data.sh --tree DIR            escanea los archivos de texto bajo DIR (se omite .git)
#   tools/audit-personal-data.sh --rev GITDIR REF      escanea cada blob de texto de REF (sin checkout)
#   tools/audit-personal-data.sh --history GITDIR      escanea las líneas agregadas por `git log --all -p`
#   tools/audit-personal-data.sh --objects GITDIR      escanea cada objeto almacenado (`git cat-file
#                                                      --batch-all-objects`): blobs de texto, objetos
#                                                      commit y tag (mensajes y encabezados),
#                                                      incluidos los inalcanzables; se omiten los árboles
# Opciones:
#   --terms FILE   patrones adicionales, uno por línea: CATEGORY<TAB>PERL-REGEX[<TAB>PLACEHOLDER]
#                  (direcciones del laboratorio, nombres de host/almacenamiento, nombres de personas). Por omisión: $AUDIT_TERMS_FILE.
#                  Mantenga ese archivo fuera de todo repositorio: los valores que nombra son lo que este
#                  script busca.
#   --allow FILE   excepciones revisadas, una por línea: CATEGORY<TAB>PERL-REGEX comparada con el
#                  valor (CATEGORY "*" = cualquiera). Los valores coincidentes se cuentan como permitidos, no se imprimen.
#   --label TEXT   prefijo de cada línea de hallazgo (p. ej. el nombre del repositorio).
#
# Salida: una línea por hallazgo
#   <label> <CATEGORY> <location> v=<value-id> <extracto enmascarado>
# donde <location> es path:line (tree/rev), commit:path:line (history) o TYPE:sha:line (objects,
# TYPE blob/commit/tag, sha = los primeros 10 dígitos hex del objeto) y <value-id> es los
# primeros 10 dígitos hex del SHA-256 del valor, de modo que los hallazgos puedan agruparse y compararse
# entre puntas e historial sin imprimir el valor. Sigue un resumen:
#   SUMMARY <label> <CATEGORY> findings=N distinct=M allowed=K
# Los valores nunca se imprimen en claro: los reemplaza un placeholder de terms; si no, una máscara conserva
# solo el primer y el último carácter.  Solo lectura. Estado de salida: 0 cuando el escaneo se ejecutó (los hallazgos se
# reportan, no son un error); 2 ante un uso incorrecto o cuando no se puede leer un archivo --terms/--allow, de modo que una
# ruta de terms mal escrita nunca produzca un reporte limpio en silencio.
#
# Categorías genéricas: IP-PRIVATE (RFC 1918), MAC, PHONE (7-15 dígitos, + opcional, revisado
# a mano), EMAIL (menos la identidad del proyecto, example.*, noreply de GitHub, dominios upstream), HOME
# (rutas /home/<user>), PVE (IDs de token de Proxmox, rutas de nodo, VMID de qm/pct), CRED (valores literales de
# secret/password en líneas tipo configuración). Los términos agregan sus propias categorías.

set -u
mode="" target="" ref="" label="-" allow="" terms="${AUDIT_TERMS_FILE:-}"
while [ $# -gt 0 ]; do
  case "$1" in
    --tree) mode=tree; target=${2:-}; shift $(($# < 2 ? $# : 2)) ;;
    --rev) mode=rev; target=${2:-}; ref=${3:-}; shift $(($# < 3 ? $# : 3)) ;;
    --history) mode=history; target=${2:-}; shift $(($# < 2 ? $# : 2)) ;;
    --objects) mode=objects; target=${2:-}; shift $(($# < 2 ? $# : 2)) ;;
    --terms) terms=${2:-}; shift $(($# < 2 ? $# : 2)) ;;
    --allow) allow=${2:-}; shift $(($# < 2 ? $# : 2)) ;;
    --label) label=${2:-}; shift $(($# < 2 ? $# : 2)) ;;
    -h|--help) sed -n '2,36p' "$0"; exit 0 ;;
    *) echo "audit-personal-data: unknown argument: $1" >&2; exit 2 ;;
  esac
done
if [ -z "$mode" ] || [ -z "$target" ] || { [ "$mode" = rev ] && [ -z "$ref" ]; }; then
  sed -n '2,36p' "$0" >&2; exit 2
fi
if [ "$mode" != tree ] && ! git --git-dir="$target" rev-parse -q --git-dir >/dev/null 2>&1; then
  echo "audit-personal-data: not a git directory: $target" >&2; exit 2
fi
for f in "$terms" "$allow"; do
  if [ -n "$f" ] && [ ! -r "$f" ]; then
    echo "audit-personal-data: cannot read $f" >&2; exit 2
  fi
done

export APD_MODE=$mode APD_TARGET=$target APD_REF=$ref APD_LABEL=$label APD_ALLOW=$allow APD_TERMS=$terms
perl -e '
use strict; use warnings; use Digest::SHA qw(sha256_hex); use File::Find;
my ($mode,$target,$ref,$label)=@ENV{qw(APD_MODE APD_TARGET APD_REF APD_LABEL)};

# ---- patterns -------------------------------------------------------------------------------
my $oct = qr/(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)/;
my @pat = (
  [IP_PRIVATE => qr/(?<![\d.])(?:10\.$oct|172\.(?:1[6-9]|2\d|3[01])|192\.168)\.$oct\.$oct(?![\d]|\.\d)/],
  [MAC        => qr/(?<![0-9A-Fa-f:])(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}(?![0-9A-Fa-f:])/],
  [EMAIL      => qr/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}/],
  [HOME       => qr{/home/(?!\*|\$|<|\{|(?:user|runner|username|ci|builder|build|USER)(?:/|\b))[A-Za-z_][A-Za-z0-9_.-]*}],
  [PVE        => qr/\b[\w.-]+\@(?:pve|pam)![\w-]+|\/nodes\/[\w-]+\/(?:qemu|lxc)\/\d+|\b(?:qm|pct)\s+(?:start|stop|shutdown|destroy|clone|set|config|status|reset|snapshot|rollback|create|guest\s+exec|terminal)\s+\d{3,5}\b/],
  [PHONE      => qr/(?<![\w.:\/#=%-])\+?\d{7,15}(?![\w.:\/%-])/],
  [CRED       => qr/^\s*[+]?\s*(?:secret|password|passwd|md5_cred|auth_password|amimgrpass|ampmgrpass|ampdbpass|dbpass\w*|mysql_root_password)\s*[=:]\s*["\x27]?(?![\$<{%])[^\s"\x27;,]{4,}/i],
);
my %label_of = (IP_PRIVATE=>"IP-PRIVATE");

my @terms; # [cat, re, placeholder]
if (my $f=$ENV{APD_TERMS}) { open my $fh,"<",$f or die "audit-personal-data: cannot read terms file $f: $!\n"; while(<$fh>){ chomp; next if /^\s*(#|$)/;
  my ($c,$r,$p)=split /\t/; next unless defined $r; push @terms,[$c,qr/$r/,$p]; } }
my @allow;
if (my $f=$ENV{APD_ALLOW}) { open my $fh,"<",$f or die "audit-personal-data: cannot read allow file $f: $!\n"; while(<$fh>){ chomp; next if /^\s*(#|$)/;
  my ($c,$r)=split /\t/; next unless defined $r; push @allow,[$c,qr/$r/]; } }

# valores permitidos incorporados
my $email_ok = qr/^(?:taniapbx\@gmail\.com|[^@]+\@(?:[\w-]+\.)*example\.(?:com|org|net)|[^@]+\@users\.noreply\.github\.com|noreply\@github\.com|[^@]+\@(?:[\w-]+\.)*(?:issabel\.(?:com|org)|palosanto\.com|elastix\.(?:com|org)|freepbx\.org|sangoma\.com|digium\.com|asterisk\.org|debian\.org|php\.net|gnu\.org|fsf\.org|apache\.org|mozilla\.org|kernel\.org|w3\.org|localhost|localdomain|invalid|test|example))$/i;
sub builtin_allowed { my ($c,$v,$line)=@_;
  if ($c eq "EMAIL") { return 1 if $v =~ $email_ok; return 1 if $v =~ /\.(?:png|jpg|gif|svg|js|css|php)$/i;
    return 1 if $v =~ /^[^@]+\@\d+(\.\d+)*x?\.(png|jpg)$/i;
    return 1 if $v =~ /\.(?:service|target|socket|timer|mount|path|slice|scope|device)$/i;  # systemd units
    return 1 if $v =~ /^git\@(?:github|gitlab)\.com$/i; return 0; }
  if ($c eq "PHONE") { my $d=$v; $d=~s/^\+//;
    return 1 if $d =~ /^(\d)\1+$/;                       # 0000000, 1111111
    return 1 if $d =~ /^(?:0123456|1234567|12345678|123456789|1234567890|9876543)/;
    return 1 if $d =~ /^555\d{4}$/ || $d =~ /^\d{3}555\d{4}$/;   # 555-xxxx fictitious (NANP)
    return 1 if $line =~ /\b(?:runs?|run_id|job|jobs|bytes|size|KiB|MiB|GiB|inode|pid|uid|gid|serial|seed|offset|timestamp|epoch|id)\b\W{0,15}\Q$v\E/i;
    return 1 if length($d)==10 && $d =~ /^1[5-9]\d{8}$/;  # epoch timestamps
    return 1 if length($d)>=12 && $d =~ /^20[0-3]\d[01]\d[0-3]\d/; # YYYYMMDD... stamps
    return 1 if length($d)==8 && $d =~ /^(?:19|20)\d\d[01]\d[0-3]\d$/; # dates
    return 0; }
  if ($c eq "MAC") { return 1 if $v =~ /^(?:00:){5}00$/ || $v =~ /^(?:ff:){5}ff$/i;
    return 1 if $v =~ /^.[26aeAE]:/;          # locally administered (test-made, not hardware)
    return 1 if $v =~ /^00:(?:00:){4}0\d$/;   # 00:00:00:00:00:0N fixtures
    return 0; }
  return 0;
}
sub allowed { my ($c,$v,$line)=@_; return 1 if builtin_allowed($c,$v,$line);
  for my $a (@allow){ return 1 if ($a->[0] eq "*" || $a->[0] eq $c) && $v =~ $a->[1]; } return 0; }

sub mask { my ($c,$v)=@_; my $l=length $v;
  return "*" x $l if $l<=4;
  if ($c eq "IP_PRIVATE") { my @o=split /\./,$v; return "$o[0].$o[1].*.*"; }
  return substr($v,0,2)."***".substr($v,-2); }

my (%n,%distinct,%allowed_n);
sub scan_line { my ($loc,$line)=@_;
  return if length($line) > 4000;  # minified blobs
  my @hits;
  for my $t (@terms) { while ($line =~ /$t->[1]/g) { my $v=$&; next if $v eq "";
      push @hits,[$t->[0],$v,$-[0],$+[0],$t->[2]]; } }
  my @tspan = map { [$_->[2],$_->[3]] } @hits;
  my @maskonly;
  for my $p (@pat) { my ($c,$re)=@$p; while ($line =~ /$re/g) { my $v=$&;
      my ($s,$e)=($-[0],$+[0]);
      if (grep { $s < $_->[1] && $e > $_->[0] } @tspan) { push @maskonly,[$c,$v]; next; }  # a terms hit covers it: mask only
      if ($c eq "CRED") { ($v)= $v =~ /[=:]\s*["\x27]?(\S+)$/; $v//=$&; }
      push @hits,[$c,$v,$s,$e,undef]; } }
  return unless @hits;
  my @rep;
  for my $h (@hits) { my ($c,$v,$s,$e,$ph)=@$h; my $cl=$label_of{$c}//$c;
    if (!defined $ph && allowed($c,$v,$line)) { $allowed_n{$cl}++; next; }
    push @rep,$h; }
  return unless @rep;
  # masked excerpt: every reported value replaced
  my $ex=$line; $ex =~ s/^\s+//;
  for my $h (sort { length($b->[1]) <=> length($a->[1]) } @rep, @maskonly) { my $m=defined $h->[4] ? $h->[4] : mask($h->[0],$h->[1]);
    $ex =~ s/\Q$h->[1]\E/$m/g; }
  # nunca imprimir otros secretos: recortar los extractos largos
  $ex = substr($ex,0,160)."..." if length($ex)>160;
  $ex =~ s/[\x00-\x1f]/ /g;
  my %seen;
  for my $h (@rep) { my ($c,$v)=@$h; my $cl=$label_of{$c}//$c; next if $seen{"$cl\0$v"}++;
    my $id=substr(sha256_hex($v),0,10);
    $n{$cl}++; $distinct{$cl}{$id}=1;
    print "$label $cl $loc v=$id $ex\n"; }
}
sub is_binary { my $r=shift; return index(substr($$r,0,8000),"\0")>=0; }
sub scan_blob { my ($path,$r)=@_; return if is_binary($r);
  my $i=0; for my $l (split /\n/,$$r,-1) { $i++; scan_line("$path:$i",$l); } }

if ($mode eq "tree") {
  find({ no_chdir=>1, wanted=>sub { if (-d $_ && $_ =~ m{/\.git$}) { $File::Find::prune=1; return; }
    return unless -f $_ && !-l $_; return if -s $_ > 20_000_000;
    open my $fh,"<:raw",$_ or return; local $/; my $c=<$fh>; close $fh; my $p=$_; $p =~ s{^\Q$target\E/?}{};
    scan_blob($p,\$c); } }, $target);
} elsif ($mode eq "rev") {
  open my $ls,"-|","git","--git-dir=$target","ls-tree","-r","-z","--full-tree",$ref or die;
  local $/="\0"; my @e; while(<$ls>){ chomp; my ($meta,$p)=split /\t/,$_,2; my (undef,$type,$sha)=split / /,$meta;
    push @e,[$sha,$p] if $type eq "blob"; } close $ls; $/="\n";
  require IPC::Open2; my $pid=IPC::Open2::open2(my $out,my $in,"git","--git-dir=$target","cat-file","--batch");
  binmode $out; binmode $in;
  for my $e (@e) { print $in "$e->[0]\n"; $in->flush; my $h=<$out>; my $sz=(split / /,$h)[2]//0;
    my $c=""; my $got=0; while ($got<$sz) { my $k=read($out,$c,$sz-$got,$got); last unless $k; $got+=$k; }
    read($out,my $nl,1); scan_blob($e->[1],\$c) if $sz <= 20_000_000; }
  close $in; waitpid $pid,0;
} elsif ($mode eq "objects") {
  open my $ob,"-|","git","--git-dir=$target","cat-file","--batch-all-objects","--unordered","--batch" or die;
  binmode $ob;
  while (my $h=<$ob>) { chomp $h; my ($sha,$type,$sz)=split / /,$h; die "audit-personal-data: bad cat-file line\n" unless defined $sz;
    my $c=""; my $got=0; while ($got<$sz) { my $k=read($ob,$c,$sz-$got,$got); last unless $k; $got+=$k; }
    read($ob,my $nl,1);
    next unless $type eq "blob" || $type eq "commit" || $type eq "tag";
    scan_blob("$type:".substr($sha,0,10),\$c) if $sz <= 20_000_000; }
  close $ob or die "audit-personal-data: git cat-file failed\n";
} else {
  open my $lg,"-|","git","--git-dir=$target","log","--all","-p","-U0","--no-color","--no-ext-diff","--no-textconv","--format=\@\@\@COMMIT %h" or die;
  my ($c,$p,$ln)=("?","?",0);
  while (my $l=<$lg>) { chomp $l;
    if ($l =~ /^\@\@\@COMMIT (\S+)/) { $c=$1; next; }
    if ($l =~ m{^\+\+\+ (?:b/)?(.*)$}) { $p=$1; next; }
    if ($l =~ /^\@\@ -\S+ \+(\d+)/) { $ln=$1; next; }
    if ($l =~ /^\+(.*)$/s) { scan_line("$c:$p:$ln",$1); $ln++; next; }
  }
}
my %all=map {$_=>1} (keys %n, keys %allowed_n);
for my $c (sort keys %all) { printf "SUMMARY %s %s findings=%d distinct=%d allowed=%d\n",$label,$c,$n{$c}//0,
  scalar(keys %{$distinct{$c}//{}}),$allowed_n{$c}//0; }
printf "SUMMARY %s TOTAL findings=%d\n",$label,eval{my $s=0;$s+=$_ for values %n;$s};
' || exit 2
exit 0
