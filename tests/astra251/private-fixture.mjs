import fs from 'node:fs';
import path from 'node:path';
import {tmpdir} from 'node:os';
import {execFileSync} from 'node:child_process';

export function fixtureFolders() {
  // Run the Windows PowerShell ACL helper with the built-in Windows modules.
  if(process.platform==='win32')process.env.PSModulePath=path.join(process.env.SystemRoot,'System32','WindowsPowerShell','v1.0','Modules');
  const dir=fs.mkdtempSync(path.join(fs.realpathSync(tmpdir()),'build-fixture-'));
  const output=path.join(dir,'build-restored');
  const protect=folder=>{
    if(process.platform==='win32')execFileSync('powershell.exe',[
      '-NoProfile','-NonInteractive','-ExecutionPolicy','Bypass','-File',
      path.resolve('tools/tarot-bulk-loader/protect_private_folder.ps1'),
      '-Path',folder,'-NewEmptyBuild','-ExpectedParent',path.dirname(folder)
    ],{windowsHide:true,timeout:30000});
  };
  protect(dir);
  fs.mkdirSync(output,{mode:0o700});
  protect(output);
  return {dir,output,input:path.join(dir,'backup.sql')};
}
