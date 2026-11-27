"""Bounded STAGE record reader. Equipment and carried drops are distinct fields."""
from binary_reader import Reader, fixed_records


def decode_stage_records(data, source='<stage>'):
    records=[]
    for index, raw in enumerate(fixed_records(data, 28, source)):
        reader=Reader(raw, f'{source}:record{index}')
        ident, class_id, level, direction=reader.unpack('<4H')
        x, y=reader.unpack('<2i')
        state, team=reader.unpack('<2H')
        equipment=list(reader.unpack('<2H'))
        drop_item, drop_gold=reader.unpack('<2H')
        records.append(dict(characterId=ident,classId=class_id,level=level,direction=direction,
                            x=x,y=y,state=state,originalTeam=team,equipmentIds=equipment,
                            dropItem=drop_item,dropGold=drop_gold,raw=list(raw)))
    return records
