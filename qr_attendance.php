<?php
require __DIR__ . '/includes/auth.php';
require_login();
require_permission('attendance.manage');
$pageTitle = 'QR Attendance Scanner';
require __DIR__ . '/includes/header.php';
?>
<div class="card">
  <h2>QR Attendance Scanner</h2>
  <p class="muted">Research-aligned multimodal attendance: QR is used as a supervised secondary mode with audit trail and exception workflow.</p>
  <div class="grid two-col">
    <div>
      <video id="qrVideo" autoplay playsinline style="width:100%;max-height:360px;border-radius:18px;background:#000"></video>
      <div class="actions" style="margin-top:14px">
        <button class="btn" id="startScan" type="button">Start Camera Scan</button>
        <button class="btn secondary" id="stopScan" type="button">Stop</button>
      </div>
    </div>
    <div>
      <h3>Manual QR / Employee Number</h3>
      <p class="muted">Accepted QR value: <b>NO001</b> or JSON <b>{"employee_no":"NO001"}</b></p>
      <form id="manualQrForm">
        <div class="form-group"><label>QR Value / Employee No</label><input id="qrValue" required placeholder="NO001"></div>
        <div class="form-group" style="margin-top:12px"><label>Mode</label><select id="eventType"><option value="check_in">Check In</option><option value="check_out">Check Out</option></select></div>
        <button class="btn" style="margin-top:16px">Mark Attendance</button>
      </form>
      <div id="scanResult" class="alert" style="display:none;margin-top:16px"></div>
    </div>
  </div>
</div>
<script>
const resultBox=document.getElementById('scanResult');
function showResult(ok,msg){resultBox.style.display='block';resultBox.className='alert '+(ok?'success':'error');resultBox.textContent=msg;}
async function markAttendance(value){
 const res=await fetch('<?= BASE_URL ?>/api/qr_attendance.php',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({qr_value:value,event_type:document.getElementById('eventType').value})});
 const data=await res.json(); showResult(data.ok, data.message || 'Done');
}
document.getElementById('manualQrForm').addEventListener('submit',e=>{e.preventDefault();markAttendance(document.getElementById('qrValue').value.trim());});
let stream=null, detector=null, scanning=false;
document.getElementById('startScan').onclick=async()=>{
 if(!('BarcodeDetector' in window)){showResult(false,'Camera QR scanning is not supported in this browser. Use manual field.');return;}
 detector=new BarcodeDetector({formats:['qr_code']}); stream=await navigator.mediaDevices.getUserMedia({video:{facingMode:'environment'}});
 const video=document.getElementById('qrVideo'); video.srcObject=stream; scanning=true; scanLoop();
};
document.getElementById('stopScan').onclick=()=>{scanning=false;if(stream){stream.getTracks().forEach(t=>t.stop());}};
async function scanLoop(){
 if(!scanning) return;
 const video=document.getElementById('qrVideo');
 try{ const codes=await detector.detect(video); if(codes.length){ scanning=false; document.getElementById('qrValue').value=codes[0].rawValue; await markAttendance(codes[0].rawValue); } }catch(e){}
 requestAnimationFrame(scanLoop);
}
</script>
<?php require __DIR__ . '/includes/footer.php'; ?>
