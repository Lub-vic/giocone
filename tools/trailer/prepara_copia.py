"""Prepara la COPIA del progetto per le registrazioni: aggancia il regista e ferma gli eventi della storia
(nelle scene di prova il rapimento partirebbe da solo). Non va mai usato sul progetto vero."""
import sys

p = sys.argv[1] + '/scripts/main.gd'
s = open(p, 'rb').read().decode()
crlf = '\r\n' in s
s = s.replace('\r\n', '\n')

if 'TrailerDirector' not in s and 'trailer_director.gd' not in s:
    head = 'func _ready() -> void:\n'
    i = s.index(head) + len(head)
    s = s[:i] + ('\tfor trailer_arg in OS.get_cmdline_user_args():\n\t\tif trailer_arg.begins_with("--trailer="):\n'
                 '\t\t\tload("res://scripts/trailer_director.gd").run.call_deferred(self)\n') + s[i:]

quiet = '\t\tStory.update(self, get_process_delta_time())\n\t\tStoryBeats.update(self, get_process_delta_time())\n'
guard = '\t\tif " ".join(OS.get_cmdline_user_args()).find("--trailer=") < 0:\n'
if guard not in s:
    assert s.count(quiet) == 1, 'eventi della storia non trovati'
    s = s.replace(quiet, guard + ''.join('\t' + line + '\n' for line in quiet.rstrip('\n').split('\n')))

open(p, 'wb').write((s.replace('\n', '\r\n') if crlf else s).encode())
print('copia pronta; storia ferma:', guard in s)
