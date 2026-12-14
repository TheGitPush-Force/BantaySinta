<!--BantaySinta Server Camera Page-->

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
                <h5><strong>Dashboard</strong></h5>
            </div>

            <div class="col-12 rounded d-flex ">
                <div class="col">
                    <img id="feed" class="img-fluid d-block ms-0 mx-auto p-1 bg-grey rounded rounded-3"
                        alt="Main Camera" style="width:750px;height:420px;">
                    <div class="d-flex p-1 gap-4 ms-2 mt-1">
                        <a href="" class="btn bg-grey rounded rounded-3 p-3 px-5">Camera 1</a>
                        <a href="" class="btn bg-grey rounded rounded-3 p-3 px-5">Camera 2</a>
                        <!-- <a href="" class="btn bg-grey rounded rounded-3 p-3 px-5">Camera 3</a>
                        <a href="" class="btn bg-grey rounded rounded-3 p-3 px-5">Camera 4</a> -->
                    </div>
                </div>

                <div class="bg-grey text-white d-flex flex-column align-items-center justify-content-center rounded-3 me-4"
                    style="width:400px;height:420px;">
                    <!-- <img src="../../public/assets/verified.png" class="img-fluid d-block mx-auto bg-grey rounded rounded-circle mb-2"
                        alt="Secondary Camera" style="width:80px;height:80px;">
                    <h2 class="text-black mt-4">Verified!</h2>
                    <h3 class="text-black mt-5">Name Detected:</h3>
                    <h3 class="text-black">Juan Mayer</h3> -->
                </div>
                <!-- <div class="flex-column">
                    <div class="bg-secondary text-white d-flex align-items-center justify-content-center rounded-3 shadow mt-2"
                        style="width:350px;height:200px;">Camera 2 (not connected)</div>
                    <div class="bg-secondary text-white d-flex align-items-center justify-content-center rounded-3 shadow mt-2"
                        style="width:350px;height:200px;">Camera 2 (not connected)</div>

                    </a>
                </div> -->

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