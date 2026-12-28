document.querySelectorAll("[data-math-style]").forEach((el) => {
  katex.render(el.textContent, el, {
    displayMode: el.dataset.mathStyle === "display",
    throwOnError: false,
  });
});
