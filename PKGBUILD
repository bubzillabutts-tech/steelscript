# Maintainer: kendomayun <your.email@example.com>
pkgname=steelscript
pkgver=2.0.1
pkgrel=1
pkgdesc="A simpler, Rust-inspired compiled programming language (.st) with 2D/3D graphics and physics"
arch=('x86_64')
url="https://archlinux.org"
license=('NONE')
depends=('bash' 'gcc' 'python' 'raylib')
makedepends=('shc')
source=(
    '.conf'
    'main.sh'
    'name.sh'
    'version.sh'
    'packages.sh'
    'transpile.sh'
    'steel-lang.xml'
    'text-x-steel.svg'
)
sha256sums=('497acc5d6b14275105fd723389099f00c374094755c115b3914d119662b15f7f'
            '7cf6507192852100a4e98f116bf4103781d735b648e26966679e3fe60fbaab37'
            'a64290a8d77a627fab138aac7bd43f67700f9db3b12cdaa653c4024e1cbc33aa'
            'b4e11a91ee92cf3a17d2f641175f311d3f6b858345ee50dbe16adca4d978266d'
            'f4684ab80897b3fad0abcf4f0a65eaa8a5480978e99d6e5e2a78288b0ca666e8'
            'd2a8ca8d866289129d737b2f4f9ad7148ea307cc61fa618964d5ec460599273b'
            '86b5701fd6e9d1c5ade51bc1ff11f77548ed4df6a58be53ec58b9e11479e6da4'
            '85f1ee0e1c82af01b9fccadc891b98498709c03255a160d1399cc84726bf49ba')

build() {
    cd "$srcdir"
    shc -f "main.sh" -o "steel"
    rm -f "main.sh.x.c"
    mkdir -p ".helpers"
    for helper in name version packages transpile; do
        shc -f "${helper}.sh" -o ".helpers/$helper"
        rm -f "${helper}.sh.x.c"
    done
}

package() {
    cd "$srcdir"
    install -Dm755 "steel" "$pkgdir/usr/share/steel/steel"
    install -Dm644 ".conf" "$pkgdir/usr/share/steel/.conf"
    for helper in name version packages transpile; do
        install -Dm755 ".helpers/$helper" "$pkgdir/usr/share/steel/.helpers/$helper"
    done
    install -dm755 "$pkgdir/usr/share/steel/runtime"
    install -Dm644 "$startdir/runtime/"*.h "$pkgdir/usr/share/steel/runtime/"
    install -dm755 "$pkgdir/usr/bin"
    ln -s "/usr/share/steel/steel" "$pkgdir/usr/bin/steel"
    install -Dm644 "steel-lang.xml" "$pkgdir/usr/share/mime/packages/steel-lang.xml"
    install -Dm644 "text-x-steel.svg" "$pkgdir/usr/share/icons/hicolor/scalable/mimetypes/text-x-steel.svg"
}
