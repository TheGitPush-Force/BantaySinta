<?php
$api = 'http://localhost:5000';
?>

<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Camera</title>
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
        <div class="col-11 mx-auto mt-3">

            <div class="border-bottom border-secondary border-2 mb-3">
                <h5><strong>Monitor View</strong> - <span id="camName">Camera 1</span></h5>
            </div>

            <div class="col-12 rounded d-flex">
                <div class="col">
                    <img id="feed" class="img-fluid d-block ms-0 mx-auto p-1 bg-grey rounded rounded-3"
                        alt="Camera feed" style="width:750px;height:420px;object-fit:contain;">
                    <div class="d-flex p-1 gap-4 ms-2 mt-1">
                        <button type="button" class="btn btn-warning rounded rounded-3 p-3 px-5" data-cam="1">Camera 1</button>
                        <button type="button" class="btn bg-grey rounded rounded-3 p-3 px-5" data-cam="2">Camera 2</button>
                    </div>
                </div>

                <div class="bg-grey text-white d-flex flex-column align-items-center justify-content-center rounded-3 me-4"
                    style="width:400px;height:420px;">
                </div>
            </div>
        </div>
    </div>

    <div class="position-fixed bottom-0 start-0 m-1 rounded rounded-5 d-flex align-items-center">
        <?php include __DIR__ . '/../includes/notify.php'; ?>
        <a href="dashboard.php" class="btn btn-warning m-4 ms-1 me-1 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 125px; height: 45px; z-index: 1050;">
            <div class="p">Dashboard</div>
        </a>
        <a href="clientcam.php" class="btn btn-warning m-4 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 125px; height: 45px; z-index: 1050;">
            <div class="p">Client Mode</div>
        </a>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/js/bootstrap.bundle.min.js"
        integrity="sha384-WyOxWvTyr1QaMPfiPJSv76iReVthorl5uWlFtZPyK0IEB0hGzo9y5Bp9mYanr8Bu"
        crossorigin="anonymous"></script>
    <script>
        const timestamp = document.getElementById('timestamp');
        setInterval(() => timestamp.textContent = new Date().toString(), 1000);

        const API = '<?= $api ?>';
        const feed = document.getElementById('feed');
        const buttons = document.querySelectorAll('[data-cam]');
        let cam = '1';

        function connect() {
            feed.src = API + '/video_feed?cam=' + cam + '&t=' + Date.now();
        }
        feed.onerror = () => setTimeout(connect, 3000);

        buttons.forEach(btn => btn.addEventListener('click', () => {
            cam = btn.dataset.cam;
            document.getElementById('camName').textContent = 'Camera ' + cam;
            buttons.forEach(b => {
                b.classList.toggle('btn-warning', b === btn);
                b.classList.toggle('bg-grey', b !== btn);
            });
            connect();
        }));
        connect();
    </script>
</body>

</html>