// Keep the existing CLI on the reviewed 140 baker. The 123 bank is owned by bake_pressure_beam.py.
const {execFileSync} = require('node:child_process');
const path = require('node:path');
execFileSync(process.env.PYTHON || 'python', [path.join(__dirname,'bake_spirit_motion.py'),'--publish'], {stdio:'inherit'});
