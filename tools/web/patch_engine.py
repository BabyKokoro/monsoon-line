"""Small repairs to the start script that Godot exports. Usage: python3 patch_engine.py build/web/index.js [test]

1. Before each frame is shown, the script asks the graphics driver whether clipping is on. The browser then has to wait for
   all drawing so far, so processor and graphics card stop working side by side. The answer is now remembered instead.
2. The page kept a second copy of each finished picture and an unused depth buffer. Neither is needed.
3. The trial version keeps its settings apart from the real game."""
import sys,pathlib
p=pathlib.Path(sys.argv[1]); t=p.read_text()
def sub(a,b):
    global t
    assert t.count(a)==1,('the engine script has changed',a[:80],t.count(a)); t=t.replace(a,b)
sub('blitOffscreenFramebuffer:context=>{var gl=context.GLctx;var prevScissorTest=gl.getParameter(3089);','blitOffscreenFramebuffer:context=>{var gl=context.GLctx;var prevScissorTest=gl.clipOn;')
sub('var gl=context.GLctx;var fbo=gl.createFramebuffer();gl.bindFramebuffer(36160,fbo);','var gl=context.GLctx;const on=gl.enable.bind(gl),no=gl.disable.bind(gl);gl.clipOn=false;gl.enable=x=>{if(x===3089)gl.clipOn=true;on(x)};gl.disable=x=>{if(x===3089)gl.clipOn=false;no(x)};var fbo=gl.createFramebuffer();gl.bindFramebuffer(36160,fbo);')
sub('if(webGLContextAttributes.renderViaOffscreenBackBuffer)webGLContextAttributes["preserveDrawingBuffer"]=true;','if(webGLContextAttributes.renderViaOffscreenBackBuffer){webGLContextAttributes.preserveDrawingBuffer=false;webGLContextAttributes.depth=false;webGLContextAttributes.stencil=false;webGLContextAttributes.powerPreference="high-performance"}')
if 'test' in sys.argv[2:]:
    sub('IDBFS.indexedDB().open(name,','IDBFS.indexedDB().open("monsoon-line-test"+name,')
p.write_text(t); print('ENGINE SCRIPT OK')
