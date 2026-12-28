# frozen_string_literal: true

module SpinDash
  STYLE = <<~CSS.freeze
    :root { color-scheme: light; font-family: system-ui, sans-serif; color: #162338; background: #f3f5f9; }
    * { box-sizing: border-box; }
    body { margin: 0; line-height: 1.5; }
    header { background: #14223a; color: #fff; }
    header > div, main { max-width: 64rem; margin: auto; padding: 1rem clamp(1rem, 4vw, 2.5rem); }
    header strong { font-size: 1.15rem; }
    nav { display: flex; flex-wrap: wrap; gap: .25rem .6rem; margin-top: .5rem; }
    nav a { color: #e2eafb; border-radius: .3rem; padding: .4rem .5rem; }
    nav a[aria-current] { background: #30476e; color: #fff; }
    main { overflow-wrap: anywhere; padding-top: 1.75rem; }
    h1, h2 { margin: 0 0 .7rem; line-height: 1.2; }
    h1 { font-size: clamp(1.65rem, 5vw, 2.25rem); }
    h2 { font-size: 1.15rem; }
    a { color: #204f99; text-underline-offset: .16em; }
    :focus-visible { outline: .2rem solid #ba5300; outline-offset: .18rem; }
    nav :focus-visible { outline-color: #ffc172; }
    .counts, .jobs { padding: 0; margin: 1rem 0; list-style: none; }
    .counts { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(9rem, 100%), 1fr)); gap: .75rem; }
    .counts li, .jobs li, .panel { background: #fff; border: 1px solid #cad3e1; border-radius: .5rem; padding: 1rem; }
    .counts strong { display: block; font-size: 1.65rem; }
    .jobs { display: grid; gap: .6rem; }
    .jobs li { display: grid; gap: .25rem; }
    .meta { color: #48576f; }
    dl { margin: 0; display: grid; grid-template-columns: minmax(5.5rem, auto) 1fr; gap: .5rem 1rem; }
    dt { font-weight: 650; }
    dd { margin: 0; }
    .notice { background: #e5edf9; border-left: .25rem solid #315da4; padding: .75rem 1rem; }
    .actions { margin-top: 1rem; }
    .actions form + form { margin-top: .9rem; }
    label { display: block; font-weight: 650; }
    textarea { display: block; width: min(100%, 32rem); margin: .35rem 0 .7rem; padding: .5rem; font: inherit; }
    button { color: #fff; background: #204f99; padding: .5rem .8rem; min-height: 2.75rem;
      border: 1px solid transparent; border-radius: .3rem; font: inherit; cursor: pointer; }
    button.dismiss { color: #162338; background: #fff; border-color: #687990; }
    @media (max-width: 28rem) { dl { grid-template-columns: 1fr; gap: .15rem; } dd + dt { margin-top: .5rem; } }
  CSS
end
