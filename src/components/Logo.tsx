interface LogoProps {
  tamano?: number;
}

// Logo real de GMV Detailing Services (imagen).
// `tamano` es la altura en px; el ancho se ajusta solo (el logo es rectangular,
// 563x250, o sea ~2.25 de ancho por cada 1 de alto).
// Se limita a 90px de alto como máximo para que nunca salga gigante,
// aunque en algún sitio se le pase un tamano mayor.
function Logo({ tamano = 30 }: LogoProps) {
  const altura = Math.min(tamano, 90);
  const ancho = Math.round(altura * 2.25);
  return (
    <img
      src="/logo-gmv.png"
      alt="GMV Detailing Services"
      width={ancho}
      height={altura}
      style={{ width: ancho, height: altura, maxWidth: "100%", display: "block" }}
    />
  );
}

export default Logo;
