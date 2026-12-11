<?php
$api = 'http://localhost:5000';
?>

<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Camera</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet"
        integrity="sha384-yEPZ7jP9S0QKiUQ0m3jjsO4ProIW7wvR9gXkI7JOGa2XVsw53Yke2bsdkBbjmmiX" crossorigin="anonymous">
    <link rel="stylesheet" href="style.css">
</head>

<body>
    <!-- navbar -->
    <nav class="navbar bg-pup p-3 shadow">
        <div class="container-fluid">
            <h4 class="text-white"><strong>BantaySinta</strong></h4>
            <span id="timestamp" class="text-white"></span>
        </div>
    </nav>

    <div class="container-fluid">

        <div class="col-11 mx-auto rounded p-4 mt-2 justify-content-center d-flex">
            <img id="feed" class="img-fluid d-block mx-auto mt-2 p-1 bg-grey rounded-3 shadow"
                alt="Main Camera" style="width:800px;max-width:100%;height:auto;">
            <div class="flex-column">
                <div class="bg-secondary text-white d-flex align-items-center justify-content-center rounded-3 shadow mt-2"
                    style="width:350px;height:200px;">Camera 2 (not connected)</div>
                <div class="bg-secondary text-white d-flex align-items-center justify-content-center rounded-3 shadow mt-2"
                    style="width:350px;height:200px;">Camera 2 (not connected)</div>

                <a href="clientcam.php" class="btn btn-warning rounded rounded-4 shadow d-flex align-items-center justify-content-center mx-auto mt-3" style="width: 200px; height: 60px;">
                    <div class="h5">Switch to Client Mode</div>
                </a>
            </div>

        </div>
    </div>

    <a href="#" class="btn btn-warning position-fixed bottom-0 start-0 m-4 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 90px; height: 60px; z-index: 1050;">
        <div class="p">Notify Admin</div>
    </a>
    <a href="dashboard.php" class="btn btn-warning position-fixed bottom-0 end-0 m-4 rounded rounded-5 shadow d-flex align-items-center justify-content-center" style="width: 150px; height: 60px; z-index: 1050;">
        <div class="h5">Dashboard</div>
    </a>
    </a>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/js/bootstrap.bundle.min.js"
        integrity="sha384-WyOxWvTyr1QaMPfiPJSv76iReVthorl5uWlFtZPyK0IEB0hGzo9y5Bp9mYanr8Bu"
        crossorigin="anonymous"></script>
    <script>
        var timestamp = document.getElementById('timestamp');

        function clock() {
            timestamp.textContent = new Date().toString();
        }

        setInterval(clock, 1000);

        const API = '<?= $api ?>';
        const feed = document.getElementById('feed');

        function connect() {
            feed.src = API + '/video_feed?t=' + Date.now();
        }
        feed.onerror = () => setTimeout(connect, 3000);
        connect();
    </script>
</body>

</html>