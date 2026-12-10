<!doctype html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>BantaySinta</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/css/bootstrap.min.css" rel="stylesheet"
        integrity="sha384-yEPZ7jP9S0QKiUQ0m3jjsO4ProIW7wvR9gXkI7JOGa2XVsw53Yke2bsdkBbjmmiX" crossorigin="anonymous">
    <link rel="stylesheet" href="style.css">
</head>

<body>
    <div class="container-fluid">
        <div class="row mx-auto justify-content-center align-items-center">
            <h1 class="h1 text-center mt-4"><br><strong>BantaySinta</strong></h1>
            <h3 class="h3 text-center">A Real-time Facial Recognition Security System for PUP Sto. Tomas</h3>

            <div class="col-lg-3 col-md-8 col-12 bg-pup shadow rounded rounded-4 p-4 mt-2">

                <h4 class="text-white text-center">LOGIN</h4>

                <form method="POST" action="/" class="text-white text-center">
                    <div class="mb-3">
                        <label>Name:</label><br>
                        <input type="text" name="username" required><br>
                    </div>
                    <div class="mb-3">
                        <label>ID Number:</label><br>
                        <input type="text" name="email" required><br>
                    </div>
                    <div class="mb-3">
                        <label>Password:</label><br>
                        <input type="password" name="password" required id="loginpass"><br><br>
                        <input type="checkbox" onclick="shopass()">Show Password
                        <button type="submit" class="btn btn-warning">LOG-IN</button>
                    </div>
                    <a href="#" class=" h5 text-white">Register Here</a>
                </form>

            </div>

        </div>

    </div>


    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.9/dist/js/bootstrap.bundle.min.js"
        integrity="sha384-WyOxWvTyr1QaMPfiPJSv76iReVthorl5uWlFtZPyK0IEB0hGzo9y5Bp9mYanr8Bu"
        crossorigin="anonymous"></script>
    <script>
        function shopass() {
            var x = document.getElementById("loginpass");
            if (x.type === "password") {
                x.type = "text";
            } else {
                x.type = "password";
            }
        }
    </script>
</body>

</html>