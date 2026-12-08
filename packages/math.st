// Steel Official Package: math-package
func square(x: int) -> int = x * x
func cube(x: int) -> int = x * x * x
func average(a: float, b: float) -> float = (a + b) / 2.0
func percent(part: float, total: float) -> float = (part / total) * 100.0

func factorial(n: int) -> int = {
    var res: int = 1
    var i: int = 2
    while i <= n {
        res = res * i
        i = i + 1
    }
    return res
}

func gcd(a: int, b: int) -> int = {
    var x: int = abs_i(a)
    var y: int = abs_i(b)
    while y != 0 {
        var t: int = y
        y = x % y
        x = t
    }
    return x
}

func is_prime(n: int) -> bool = {
    if n <= 1 {
        return false
    }
    var i: int = 2
    while i * i <= n {
        if (n % i) == 0 {
            return false
        }
        i = i + 1
    }
    return true
}
