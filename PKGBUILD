# Maintainer: kendomayun <your.email@example.com>
pkgname=steelscript
pkgver=2.6.4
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
            '41d3c90908e10becc5885edf043ed848439f43566f81cdcaece9c6966f63436e'
            'a64290a8d77a627fab138aac7bd43f67700f9db3b12cdaa653c4024e1cbc33aa'
            'b4e11a91ee92cf3a17d2f641175f311d3f6b858345ee50dbe16adca4d978266d'
            'f4684ab80897b3fad0abcf4f0a65eaa8a5480978e99d6e5e2a78288b0ca666e8'
            '4dfa5b71ada47e1e8eba8d7a897343723538148867a34a41a64755093f4ad18e'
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
    install -Dm755 "$startdir/rentry_reg.py" "$pkgdir/usr/share/steel/rentry_reg.py"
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
