"""Sample-free audition recipes for ParryPierce. Status: new, pending listening."""
from sfxkit import bp, env_ad, env_exp, hp, lp, noise, norm, np, sat, sweep, t_


def _finish(x, v):
    x[:48] *= np.linspace(0, 1, 48)
    x[-480:] *= np.linspace(1, 0, 480)
    return norm(x) * v


def _metal(duration, partials, tau):
    t = t_(duration)
    return sum(amp * np.sin(2 * np.pi * hz * t) * np.exp(-t / (tau * decay))
               for hz, amp, decay in partials)


def parry_a(v=1.0, perfect=False):
    """Dry steel contact with a compact middle register; extra low body on PERFECT."""
    d = 0.24 if perfect else 0.16
    strike = bp(noise(d), 1350, 9200) * env_exp(d, 0.0024)
    steel = _metal(d, [(654, .68, .90), (1019, .47, .85), (1921, .31, 1), (3438, .19, .45)], .024)
    weight = sweep(220, 94, d, .23) * env_ad(d, .002, .041)
    return _finish(sat(.54 * strike + steel + (.56 if perfect else .18) * weight, 1.55), v)


def parry_b(v=1.0, perfect=False):
    """Brighter inharmonic plate with a short residual ring; tighter than a reward jingle."""
    d = .27 if perfect else .19
    strike = hp(noise(d), 3100) * env_exp(d, .0016)
    steel = _metal(d, [(510, .36, .70), (1237, .63, .78), (2087, .40, 1), (3761, .23, .55)], .032)
    weight = sweep(164, 76, d, .32) * env_ad(d, .002, .052)
    return _finish(sat(.45 * strike + steel + (.60 if perfect else .16) * weight, 1.3), v)


def dash_a(v=1.0, perfect=False):
    """Short air cut, with a thin electrical edge reserved for a successful evasion."""
    d = .18 if perfect else .13
    air = bp(noise(d), 900, 5600) * env_ad(d, .010, .034)
    motor = sweep(320 if perfect else 185, 1620 if perfect else 960, d, .45)
    edge = motor * env_ad(d, .005, .047) * (.43 if perfect else .20)
    return _finish(.40 * air + edge, v)


def hit_a(v=1.0, heavy=False, perfect=False):
    """Front-loaded alloy crush with descending weight for a charged or reverse-drive hit."""
    d = .47 if perfect else (.37 if heavy else .23)
    crack = bp(noise(d), 1000, 7300) * env_exp(d, .0026)
    chassis = sweep(260 if heavy else 330, 54 if perfect else (73 if heavy else 120), d, .27)
    body = chassis * env_ad(d, .002, .084 if perfect else (.062 if heavy else .034))
    ring = _metal(d, [(860, .34, 1), (1569, .22, .55)], .018)
    debris = bp(noise(d), 520, 2700) * env_ad(d, .007, .054 if heavy else .029)
    return _finish(sat(.62 * crack + .93 * body + ring + .21 * debris, 1.6), v)


def hurt_a(v=1.0):
    """Broken falling signal with two irregular pulses, distinguished from metallic success."""
    d = .23
    t = t_(d)
    pulse = sweep(550, 130, d, .47) * (1 + .35 * np.sin(2 * np.pi * 42 * t))
    static = bp(noise(d), 510, 2800) * env_exp(d, .033)
    return _finish(sat(.70 * pulse * env_ad(d, .003, .056) + .27 * static, 1.5), v)


def warning_a(v=1.0, sniper=True):
    """Lock cue with two dry timed blips, high for the sniper and low for melee."""
    d = .14 if sniper else .19
    t = t_(d)
    gap = .080 if sniper else .069
    f = 1320 if sniper else 440
    age = t - gap
    second = np.maximum(age, 0)
    a = np.sin(2 * np.pi * f * t) * env_ad(d, .002, .014)
    b = np.sin(2 * np.pi * (f * .85) * second) * np.exp(-second / .013)
    b *= np.clip(second / .002, 0, 1)
    return _finish(a + .83 * b, v)


def shot_a(v=1.0, cannon=False):
    """Electronic muzzle crack with a short rifle tail or a lower fortress pressure wave."""
    d = .48 if cannon else .20
    click = bp(noise(d), 1850, 9600) * env_exp(d, .0022)
    boom = sweep(178 if cannon else 435, 55 if cannon else 140, d, .30)
    air = lp(noise(d), 620 if cannon else 1700) * env_ad(d, .004, .074 if cannon else .024)
    return _finish(sat(.90 * click + .84 * boom * env_ad(d, .002, .066 if cannon else .030) + .28 * air, 1.6), v)


def beam_a(v=1.0):
    """Violet discharge, instantaneous ignition followed by a powered buzzing body."""
    d = .52
    t = t_(d)
    spark = hp(noise(d), 3100) * env_exp(d, .0045)
    field = sweep(153, 115, d, .6) + .34 * sweep(322, 228, d)
    body = field * (1 + .28 * np.sin(2 * np.pi * 51 * t)) * env_ad(d, .004, .115)
    return _finish(sat(.53 * spark + .65 * body, 1.55), v)
