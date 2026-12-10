<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Face Recognition</title>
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

        <div class="col-11 mx-auto rounded p-4 justify-content-center">
            <h3>Face Scanner</h3>
            <img src="..." class="img-fluid mx-auto d-block p-1 bg-grey rounded rounded-3 mx-auto shadow" alt="Main Camera"
                style="width: 1100px; height: 450px;">

            <div class="d-flex justify-content-between mt-2">
                <!-- <h2>Juan Mayer</h2>
                <h2>Verified</h2> -->
            </div>


        </div>

    </div>
    </div>

    <a href="#" class="btn btn-warning position-fixed bottom-0 start-0 m-4 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 90px; height: 60px; z-index: 1050;">
        <div class="p">Notify Admin</div>
    </a>
    <a href="servercam.php" class="btn btn-warning position-fixed bottom-0 end-0 m-4 rounded rounded-5 shadow d-flex align-items-center justify-content-center" style="width: 150px; height: 60px; z-index: 1050;">
        <div class="h5">Server Mode</div>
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
    </script>
</body>

</html>