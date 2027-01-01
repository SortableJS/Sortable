import { getRect, css, matrix, isRectEqual, indexOfObject } from './utils.js';
import Sortable from './Sortable.js';

export default function AnimationStateManager() {
	let animationStates = [],
		animationCallbackId;

	return {
		captureAnimationState() {
			animationStates = [];
			if (!this.options.animation) return;
			let children = [].slice.call(this.el.children);

			children.forEach(child => {
				if (css(child, 'display') === 'none' || child === Sortable.ghost) return;
				animationStates.push({
					target: child,
					rect: getRect(child)
				});
				let fromRect = { ...animationStates[animationStates.length - 1].rect };

				// If animating: compensate for current animation
				if (child.thisAnimationDuration) {
					let childMatrix = matrix(child, true);
					if (childMatrix) {
						fromRect.top -= childMatrix.f;
						fromRect.left -= childMatrix.e;
					}
				}

				child.fromRect = fromRect;
			});
		},

		addAnimationState(state) {
			animationStates.push(state);
		},

		removeAnimationState(target) {
			animationStates.splice(indexOfObject(animationStates, { target }), 1);
		},

		animateAll(callback) {
			if (!this.options.animation) {
				clearTimeout(animationCallbackId);
				if (typeof(callback) === 'function') callback();
				return;
			}

			let animations = [],
				animationTime = 0;

			animationStates.forEach((state) => {
				let time = 0,
					target = state.target,
					fromRect = target.fromRect,
					toRect = getRect(target),
					prevFromRect = target.prevFromRect,
					prevToRect = target.prevToRect,
					animatingRect = state.rect,
					targetMatrix = matrix(target, true);


				if (targetMatrix) {
					// Compensate for current animation
					toRect.top -= targetMatrix.f;
					toRect.left -= targetMatrix.e;
				}

				target.toRect = toRect;

				if (target.thisAnimationDuration) {
					// Could also check if animatingRect is between fromRect and toRect
					if (
						isRectEqual(prevFromRect, toRect) &&
						!isRectEqual(fromRect, toRect) &&
						// Make sure animatingRect is on line between toRect & fromRect
						(animatingRect.top - toRect.top) /
						(animatingRect.left - toRect.left) ===
						(fromRect.top - toRect.top) /
						(fromRect.left - toRect.left)
					) {
						// If returning to same place as started from animation and on same axis
						time = calculateRealTime(animatingRect, prevFromRect, prevToRect, this.options);
					}
				}

				// if fromRect != toRect: animate
				if (!isRectEqual(toRect, fromRect)) {
					target.prevFromRect = fromRect;
					target.prevToRect = toRect;

					animations.push({
						target,
						currentRect: animatingRect,
						toRect,
						duration: time || this.options.animation
					});
				}
			});

			if (animations.length) {
				// Keep custom animation hooks in control of their own transitions.
				const useBatch = this.animate === animate;
				if (useBatch) playAnimations(this, animations);

				animations.forEach(({ target, currentRect, toRect, duration: time }) => {
					if (!useBatch) this.animate(target, currentRect, toRect, time);
					animationTime = Math.max(animationTime, time);
					clearTimeout(target.animationResetTimer);
					target.animationResetTimer = setTimeout(function() {
						target.animationTime = 0;
						target.prevFromRect = null;
						target.fromRect = null;
						target.prevToRect = null;
						target.thisAnimationDuration = null;
					}, time);
					target.thisAnimationDuration = time;
				});
			}

			clearTimeout(animationCallbackId);
			if (!animations.length) {
				if (typeof(callback) === 'function') callback();
			} else {
				animationCallbackId = setTimeout(function() {
					if (typeof(callback) === 'function') callback();
				}, animationTime);
			}
			animationStates = [];
		},

		animate
	};
}

function animate(target, currentRect, toRect, duration) {
	if (duration) playAnimations(this, [{ target, currentRect, toRect, duration }]);
}

// Finish measuring every destination before applying any transforms.
// Read the list's scale once and commit all starting positions together.
function playAnimations(sortable, animations) {
	// Cancel any interrupted transitions before reading the shared scale.
	animations.forEach(({ target }) => {
		css(target, 'transition', '');
		css(target, 'transform', '');
	});

	let elMatrix = matrix(sortable.el),
		scaleX = (elMatrix && elMatrix.a) || 1,
		scaleY = (elMatrix && elMatrix.d) || 1;

	animations.forEach(({ target, currentRect, toRect }) => {
		let translateX = (currentRect.left - toRect.left) / scaleX,
			translateY = (currentRect.top - toRect.top) / scaleY;

		target.animatingX = !!translateX;
		target.animatingY = !!translateY;

		css(target, 'transform', 'translate3d(' + translateX + 'px,' + translateY + 'px,0)');
	});

	sortable.forRepaintDummy = repaint(animations.length === 1 ? animations[0].target : sortable.el);

	animations.forEach(({ target, duration }) => {
		css(target, 'transition', 'transform ' + duration + 'ms' + (sortable.options.easing ? ' ' + sortable.options.easing : ''));
		css(target, 'transform', 'translate3d(0,0,0)');
		(typeof target.animated === 'number') && clearTimeout(target.animated);
		target.animated = setTimeout(function () {
			css(target, 'transition', '');
			css(target, 'transform', '');
			target.animated = false;

			target.animatingX = false;
			target.animatingY = false;
		}, duration);
	});
}

function repaint(target) {
	return target.offsetWidth;
}


function calculateRealTime(animatingRect, fromRect, toRect, options) {
	return (
		Math.sqrt(Math.pow(fromRect.top - animatingRect.top, 2) + Math.pow(fromRect.left - animatingRect.left, 2)) /
		Math.sqrt(Math.pow(fromRect.top - toRect.top, 2) + Math.pow(fromRect.left - toRect.left, 2))
	) * options.animation;
}
