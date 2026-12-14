<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Face Recognition</title>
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

        <div class="col-11 mx-auto rounded p-2 justify-content-center">
            <h3 class="text-center"><strong>Face Scanner</strong></h3>
            <img src="..." class="img-fluid mx-auto d-block p-1 bg-grey rounded rounded-3" alt="Main Camera"
                style="width: 820px; height: 380px;">

            <div class="col-12 col-lg-8 bg-grey mx-auto p-4 mt-3 rounded rounded-3 d-flex justify-content-around gap-5">

                <!-- <div class="col-lg-8 col-12 d-flex mt-1">
                    <h4 class="text-black"><strong>Name Detected:</strong></h4>
                    <h4 class="text-black ms-3">Juan Mayer</h4>
                </div>

                <div class="col-lg-2 col-12 px-2 d-flex align-self-end gap-2">
                    <img src="../../public/assets/verified.png" class="img-fluid d-block bg-grey rounded rounded-circle shadow"
                        alt="Secondary Camera" style="width:40px;height:40px;">
                    <h4 class="text-black mt-1">Verified!</h4>
                </div> -->

            </div>

            <div class="d-flex justify-content-between mt-2">
                <!-- <h2>Juan Mayer</h2>
                <h2>Verified</h2> -->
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
    </script>
</body>

</html>