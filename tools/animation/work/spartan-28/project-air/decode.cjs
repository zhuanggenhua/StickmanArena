const {cel,sequence,action}=require('../../martial-jump/source.cjs')
const tracks={jump:sequence(),beam:action(2000).rows,down:action(2200).rows};
const sprites={};
for(const row of Object.values(tracks).flat())sprites[row.id]??=cel(row.id);
const marks=require('../../martial-jump/poses.cjs')
process.stdout.write(JSON.stringify({tracks,sprites,marks}))