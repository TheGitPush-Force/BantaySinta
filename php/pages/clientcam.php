<?php
$api = 'http://localhost:5000';
?>
<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Face Recognition</title>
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

    <div class="container-fluid mt-3 mb-5 pb-5">

        <div class="col-11 mx-auto">
            <h3 class="text-center mb-3"><strong>Face Scanner</strong></h3>

            <div class="row g-3">
                <div class="col-12 col-lg-6">
                    <div class="bg-grey rounded rounded-3 shadow p-2">
                        <h5 class="text-center"><strong>Camera 1</strong></h5>
                        <img data-cam="1" class="w-100 d-block rounded rounded-3 bg-dark" alt="Camera 1"
                            style="aspect-ratio: 4 / 3; object-fit: contain;">
                    </div>
                </div>

                <div class="col-12 col-lg-6">
                    <div class="bg-grey rounded rounded-3 shadow p-2">
                        <h5 class="text-center"><strong>Camera 2</strong></h5>
                        <img data-cam="2" class="w-100 d-block rounded rounded-3 bg-dark" alt="Camera 2"
                            style="aspect-ratio: 4 / 3; object-fit: contain;">
                    </div>
                </div>
            </div>
        </div>

    </div>

    <div class="position-fixed bottom-0 start-0 m-1 rounded rounded-5 d-flex align-items-center">
        <?php include __DIR__ . '/../includes/notify.php'; ?>
        <a href="servercam.php" class="btn btn-warning rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 125px; height: 45px; z-index: 1050;">
            <div class="p">Server Mode</div>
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

        const API = '<?= $api ?>';

        document.querySelectorAll('img[data-cam]').forEach(feed => {
            function connect() {
                feed.src = API + '/video_feed?cam=' + feed.dataset.cam + '&t=' + Date.now();
            }

            feed.onerror = () => setTimeout(connect, 3000);
            connect();
        });
    </script>
</body>

</html>