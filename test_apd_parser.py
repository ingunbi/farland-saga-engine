from compile_animation_timeline import compile_sequence
s={'script':'S100 P0-2 M0,0\nS50 P3,4 M,0,4','frames':[{} for _ in range(5)]}
compile_sequence(s)
assert len(s['timeline'])==5
assert abs(s['duration']-.4)<1e-8
assert s['motionEnd']==[0,4]
assert [f['frame'] for f in s['timeline']]==list(range(5))
print('APD_PARSER_PASS same-line S/P/M, frame ranges, speed changes and leading-comma motion')
