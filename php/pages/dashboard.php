<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Dashboard</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet"
        integrity="sha384-yEPZ7jP9S0QKiUQ0m3jjsO4ProIW7wvR9gXkI7JOGa2XVsw53Yke2bsdkBbjmmiX" crossorigin="anonymous">
    <link rel="stylesheet" href="../../public/css/style.css">
</head>

<body>
    <!-- navbar -->
    <nav class="navbar bg-pup p-4 shadow">
        <div class="container-fluid">
            <h4 class="text-white"><strong>BantaySinta</strong></h4>
            <span id="timestamp" class="text-white"></span>
        </div>
    </nav>

    <div class="container-fluid">
        <div class="row min-vh-100">
            <div class="col-lg-8 col-md-6 col-12 rounded shadow">

                <!-- Dashboard Template -->
                <div class="col-12 bg-grey p-5 rounded rounded-3 mt-3 shadow border border-black">
                    <h3><strong>Camera 1:</strong> <span id="camStatus">Checking...</span></h3><br>
                    <h3><strong>Camera 2:</strong> Not set up</h3>
                </div>

            </div>
            <div class="col-lg-4 col-md-6 col-12 bg-grey p-3 ps-3">
                <h2 class="text-dark"><strong>History</strong></h2>
                <hr>
                <div id="history"></div>
            </div>
        </div>

        <?php include __DIR__ . '/../includes/notify.php'; ?>

        <a href="servercam.php" class="btn btn-warning position-fixed bottom-0 end-0 m-4 rounded rounded-5 shadow d-flex align-items-center justify-content-center" style="width: 150px; height: 60px; z-index: 1050;">
            <div class="h5">Monitor View</div>
        </a>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/js/bootstrap.bundle.min.js"
        integrity="sha384-WyOxWvTyr1QaMPfiPJSv76iReVthorl5uWlFtZPyK0IEB0hGzo9y5Bp9mYanr8Bu"
        crossorigin="anonymous"></script>
    <script>
        var timestamp = document.getElementById('timestamp');

        function clock() {
            timestamp.textContent = new Date().toString();
        }

        setInterval(clock, 1000);

        const API = 'http://localhost:5000';
        const camStatus = document.getElementById('camStatus');
        const historyBox = document.getElementById('history');
        const seen = new Set();

        async function addCard(key) {
            const r = await fetch('student.php?student_no=' + encodeURIComponent(key));
            const s = await r.json();

            const card = document.createElement('div');
            card.className = 'col-12 bg-white rounded p-2 shadow mb-4 d-flex';

            if (s) {
                const img = document.createElement('img');
                img.src = 'student.php?photo=' + s.student_id;
                img.alt = 'profile';
                img.className = 'rounded-circle me-2 mt-1';
                img.style.cssText = 'width:50px;height:50px;object-fit:cover';
                card.appendChild(img);
            }

            const info = document.createElement('div');
            const lines = s ? [s.student_firstname + ' ' + s.student_lastname, s.student_no, s.academic_status] : [key, 'Not found in database'];
            lines.forEach((text, i) => {
                const el = document.createElement(i === 0 ? 'h5' : 'h6');
                el.className = 'ps-2';
                el.textContent = text;
                info.appendChild(el);
            });
            card.appendChild(info);
            historyBox.prepend(card);
        }

        async function poll() {
            let d = null;
            try {
                d = await (await fetch(API + '/api/status', {
                    signal: AbortSignal.timeout(3000)
                })).json();
                camStatus.textContent = d.online ? 'Active' : 'Offline';
            } catch {
                camStatus.textContent = 'Server offline';
            }
            try {
                for (const e of d?.events ?? []) {
                    if (seen.has(e.id)) continue;
                    await addCard(e.key);
                    seen.add(e.id);
                }
            } catch (err) {
                console.error('student lookup failed', err);
            }
            setTimeout(poll, 1000);
        }
        poll();
    </script>
</body>

</html>