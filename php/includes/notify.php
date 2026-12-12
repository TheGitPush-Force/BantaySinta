<!-- Notification -->

<?php
$notifyApi = $api ?? 'http://localhost:5000';
?>

<a href="#" id="notifyBtn"
    class="btn btn-warning position-fixed bottom-0 start-0 m-4 rounded rounded-5 shadow d-flex align-items-center justify-content-center"
    style="width: 110px; height: 60px; z-index: 1050;">
    <div class="p">Notify Admin</div>
</a>

<script>
    (function() {
        const notifyApi = '<?= $notifyApi ?>';
        const btn = document.getElementById('notifyBtn');
        const label = btn.querySelector('div');

        btn.addEventListener('click', async (e) => {
            e.preventDefault();
            btn.classList.add('disabled');
            try {
                const r = await fetch(notifyApi + '/api/notify', {
                    method: 'POST'
                });
                const d = await r.json();
                label.textContent = d.ok ? 'Sent ✓' : (d.error || 'Failed');
            } catch {
                label.textContent = 'Offline';
            }
            setTimeout(() => {
                label.textContent = 'Notify Admin';
                btn.classList.remove('disabled');
            }, 3000);
        });
    })();
</script>