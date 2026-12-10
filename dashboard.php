<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Dashboard</title>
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
        <div class="row min-vh-100">
            <div class="col-lg-8 col-md-6 col-12 rounded shadow">

                <!-- Dashboard Template -->
                <div class="col-12 bg-grey p-4 rounded rounded-3 mt-3 shadow border border-black">
                    <h4><strong>Camera 1:</strong> Active</h4>
                    <h4><strong>Camera 2:</strong> Active</h4>
                </div>

            </div>
            <div class="col-lg-4 col-md-6 col-12 bg-grey p-2 ps-3">
                <h2 class="text-dark"><strong>History</strong></h2>
                <hr>

                <!-- History Log Template -->
                <div class="col-12 bg-white rounded p-2 shadow mb-4 d-flex">
                    <img src=" imagesource " alt="profile" class="rounded-circle me-2 mt-1"
                        style="width: 50px; height: 50px;">
                    <div class="flex-column">
                        <h5 class="ps-2"> name </h5>
                        <h6 class="ps-2"> status </h6>
                    </div>
                </div>


            </div>
        </div>

        <a href="#" class="btn btn-warning position-fixed bottom-0 start-0 m-4 rounded rounded-4 shadow d-flex align-items-center justify-content-center" style="width: 90px; height: 60px; z-index: 1050;">
            <div class="p">Notify Admin</div>
        </a>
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
    </script>
</body>

</html>