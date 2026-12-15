<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Dashboard</title>
    <link rel="icon" type="image/x-icon" href="../../public/assets/puplogotitle.png">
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
        <div class="row">
            <div class="col-lg-8 col-md-6 col-12 rounded p-4" style="height: 90vh; overflow-y: auto;">
                
                <div class="border-bottom border-secondary border-2">
                    <h3><strong>Dashboard</strong></h3>
                </div>

                <!-- Dashboard Template -->
                <div class="col-12 bg-grey p-3 rounded rounded-3 mt-3 shadow shadow-1">
                    <h4><strong>Camera Status</strong></h4><br>

                    <div class="d-flex ms-3">
                        <img id="cam1Icon" src="../../public/assets/offline.png" class="rounded-circle me-4" style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 1:</strong> <span id="cam1Status">Checking...</span></h5>
                    </div>

                    <div class="d-flex ms-3 mt-2 ">
                        <img id="cam2Icon" src="../../public/assets/offline.png" class="rounded-circle me-4" style="width: 30px; height: 30px; object-fit: cover;">
                        <h5><strong>Camera 2:</strong> <span id="cam2Status">Checking...</span></h5>
                    </div>

                </div>

            </div>

            <div class="col-lg-4 col-md-6 col-12">
                <section class="mt-4 shadow-sm p-1 d-flex flex-column bg-grey rounded rounded-3" style="height:85vh; overflow:hidden;">
                    <header class="d-flex align-items-center mb-1 justify-content-between p-1">
                        <h3 class="my-2 ms-3"><strong>History</strong></h3>
                    </header>
                    <div id="history" class="flex-column p-2" style="overflow-y:auto; flex:1;">
                        <div class="p-2 text-center text-secondary">Loading entries...</div>
                    </div>
                    <footer class="d-flex justify-content-between align-items-center p-2">
                        <button id="newerBtn" class="btn btn-sm btn-outline-secondary" disabled>&laquo; Newer</button>
                        <span id="pageLabel" class="small text-muted">Page 1</span>
                        <button id="olderBtn" class="btn btn-sm btn-outline-secondary" disabled>Older &raquo;</button>
                    </footer>
                </section>
            </div>
            <!-- <div class="col-lg-4 col-md-6 col-12 bg-grey">
                <h3 class="text-black p-2 mt-3 ms-2"><strong>History</strong></h3>
                <div class="col-12 bg-grey p-4 ps-4 rounded rounded-3" style="height: 85vh; overflow-y: auto;">
                    <div id="history"></div>

                </div>

            </div> -->
        </div>



        <div class="position-fixed bottom-0 start-0 m-1 rounded rounded-5 d-flex align-items-center">
            <?php include __DIR__ . '/../includes/notify.php'; ?>
            <a href="servercam.php" class="btn btn-warning rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 125px; height: 45px; z-index: 1050;">
                <div class="p">Monitor View</div>
            </a>
            <?php include __DIR__ . '/../includes/register_button.php'; ?>
        </div>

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
        const historyBox = document.getElementById('history');
        let latest = null;

        function setCamera(num, online, text) {
            document.getElementById('cam' + num + 'Status').textContent = text;
            document.getElementById('cam' + num + 'Icon').src =
                '../../public/assets/' + (online ? 'online.png' : 'offline.png');
        }

        function makeCard(e) {
            const unknown = !e.student_id;
            const card = document.createElement('div');
            card.className = 'col-12 bg-white rounded p-2 shadow mb-4 d-flex' +
                (unknown ? ' border border-danger border-2' : '');

            const img = document.createElement('img');
            img.src = unknown ? 'student.php?snapshot=' + e.entry_id : 'student.php?photo=' + e.student_id;
            img.onerror = () => { img.onerror = null; img.src = '../../public/assets/offline.png'; };
            img.alt = 'profile';
            img.className = 'rounded-circle me-2 mt-1';
            img.style.cssText = 'width:50px;height:50px;object-fit:cover';

            const lines = unknown
                ? ['Unidentified person', 'Not verified - ' + e.time_label]
                : [e.full_name, e.student_no, e.academic_status, e.authorization_status + ' - ' + e.time_label];
            const info = document.createElement('div');
            lines.forEach((text, i) => {
                const el = document.createElement(i === 0 ? 'h5' : 'h6');
                el.className = 'ps-2';
                el.textContent = text;
                info.appendChild(el);
            });

            card.append(img, info);
            return card;
        }

        // ---- history pagination (5 per page, keyset cursor) ----
        const newerBtn = document.getElementById('newerBtn');
        const olderBtn = document.getElementById('olderBtn');
        const pageLabel = document.getElementById('pageLabel');

        let currentCursor = null; // null = newest page
        let cursorStack = [];     // cursors of the pages we came from (for "Newer")
        let nextCursor = null;

        async function loadHistory(force = false) {
            const url = new URL('student.php', location.href);
            url.searchParams.set('history', 1);
            if (currentCursor) {
                url.searchParams.set('before_time', currentCursor.time);
                url.searchParams.set('before_id', currentCursor.id);
            }
            const data = await (await fetch(url)).json();

            const newest = data.rows[0]?.entry_id ?? 0;
            if (force || newest !== latest) {
                if (data.rows.length) {
                    historyBox.replaceChildren(...data.rows.map(makeCard));
                } else {
                    historyBox.innerHTML = '<div class="p-2 text-center text-secondary">No entries yet</div>';
                }
                latest = newest;
            }
            nextCursor = data.next_cursor;
            olderBtn.disabled = !nextCursor;
            newerBtn.disabled = cursorStack.length === 0;
            pageLabel.textContent = 'Page ' + (cursorStack.length + 1);
        }

        olderBtn.onclick = () => {
            cursorStack.push(currentCursor);
            currentCursor = nextCursor;
            loadHistory(true).catch(err => console.error('history failed', err));
        };
        newerBtn.onclick = () => {
            currentCursor = cursorStack.pop() ?? null;
            loadHistory(true).catch(err => console.error('history failed', err));
        };

        async function poll() {
            try {
                const d = await (await fetch(API + '/api/status', {
                    signal: AbortSignal.timeout(3000)
                })).json();
                [1, 2].forEach(n => setCamera(n, d.cameras[n], d.cameras[n] ? 'Active' : 'Offline'));
            } catch {
                [1, 2].forEach(n => setCamera(n, false, 'Server offline'));
            }
            try {
                // auto-refresh only on page 1, so new entries don't pull you off the page you're reading
                if (currentCursor === null) await loadHistory();
            } catch (err) {
                console.error('history failed', err);
            }
            setTimeout(poll, 2000);
        }
        poll();
    </script>
</body>

</html>